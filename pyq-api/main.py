import os, pickle, sys, types, urllib.request
from pathlib import Path
from typing import Any
from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import bleach

DB_URL = os.getenv("PYQ_DATABASE_URL", "https://github.com/HostServer001/jee_mains_pyqs_data_base/releases/download/v007/1762787474-DataBaseChapters-v007.pkl")
CACHE = Path(os.getenv("PYQ_CACHE_DIR", "/tmp/pyq-cache"))
CACHE.mkdir(parents=True, exist_ok=True)
DB_FILE = CACHE / "jee-main-database-v007.pkl"

# The published cache contains Question and Chapter instances. These light
# compatibility classes let us read their stored attributes without importing
# the package's optional clustering/embedding stack.
def install_pickle_classes():
    package = types.ModuleType("jee_data_base"); package.__path__ = []
    core = types.ModuleType("jee_data_base.core"); core.__path__ = []
    qmod = types.ModuleType("jee_data_base.core.question")
    cmod = types.ModuleType("jee_data_base.core.chapter")
    class Question: pass
    class Chapter: pass
    Question.__module__ = qmod.__name__; Chapter.__module__ = cmod.__name__
    qmod.Question = Question; cmod.Chapter = Chapter
    package.core = core
    core.question = qmod; core.chapter = cmod
    sys.modules.update({"jee_data_base":package,"jee_data_base.core":core,
                        qmod.__name__:qmod,cmod.__name__:cmod,
                        "core":core,"core.question":qmod,"core.chapter":cmod})

def clean_html(value: Any) -> str:
    if not isinstance(value, str): return str(value or "")
    return bleach.clean(value, tags={"p","br","b","strong","i","em","u","sub","sup","span","div","table","tbody","tr","td","th","ul","ol","li","img"},
        attributes={"*":["class","style"],"img":["src","alt","width","height"]},
        protocols={"http","https","data"}, strip=True)

def load_questions():
    if not DB_FILE.exists():
        urllib.request.urlretrieve(DB_URL, DB_FILE)
    install_pickle_classes()
    class CompatibleUnpickler(pickle.Unpickler):
        def find_class(self, module, name):
            if name == "Question": return sys.modules["jee_data_base.core.question"].Question
            if name == "Chapter": return sys.modules["jee_data_base.core.chapter"].Chapter
            return super().find_class(module, name)
    with DB_FILE.open("rb") as f:
        chapters = CompatibleUnpickler(f).load()
    result = {}
    for chapter in chapters.values():
        for q in getattr(chapter, "question_dict", {}).values():
            qid = str(getattr(q, "question_id", "") or "")
            if not qid: continue
            result[qid] = q
    return result

app = FastAPI(title="Study Arena JEE PYQ API", version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["GET","POST"], allow_headers=["*"])
QUESTIONS = {}

@app.on_event("startup")
def startup():
    global QUESTIONS
    QUESTIONS = load_questions()

@app.get("/health")
def health():
    return {"status":"ok","questions":len(QUESTIONS),"source":"HostServer001/jee_mains_pyqs_data_base"}

@app.get("/filters")
def filters():
    fields = {"subject":set(),"year":set(),"chapter":set(),"topic":set(),"difficulty":set()}
    for q in QUESTIONS.values():
        for field, attr in [("subject","subject"),("year","year"),("chapter","chapter"),("topic","topic"),("difficulty","difficulty")]:
            value = getattr(q,attr,None)
            if value not in (None,""): fields[field].add(str(value))
    return {k:sorted(v, key=lambda x: (int(x) if k=="year" and x.isdigit() else x.lower())) for k,v in fields.items()}

def public_question(q):
    options = getattr(q,"options",[]) or []
    return {"id":str(q.question_id),"subject":str(getattr(q,"subject","")),
        "year":getattr(q,"year",None),"exam":str(getattr(q,"exam","")),
        "paper":str(getattr(q,"paperTitle","")),"date":str(getattr(q,"examDate","") or ""),
        "chapter":str(getattr(q,"chapter","")),"topic":str(getattr(q,"topic","")),
        "difficulty":str(getattr(q,"difficulty","")),"type":str(getattr(q,"type","")),
        "question":clean_html(getattr(q,"question","")),
        "options":[clean_html(o.get("content","") if isinstance(o,dict) else o) for o in options],
        "is_image_question":bool(getattr(q,"isImgQuestion",False)),
        "has_explanation":bool(getattr(q,"explanation",""))}

@app.get("/questions")
def questions(subject:str|None=None, year:str|None=None, chapter:str|None=None,
              topic:str|None=None, difficulty:str|None=None, limit:int=Query(25,ge=1,le=100), offset:int=0):
    rows=[]
    for q in QUESTIONS.values():
        checks=[(subject,getattr(q,"subject","")),(year,getattr(q,"year","")),
                (chapter,getattr(q,"chapter","")),(topic,getattr(q,"topic","")),
                (difficulty,getattr(q,"difficulty",""))]
        if all(want is None or str(have).lower()==want.lower() for want,have in checks):
            rows.append(public_question(q))
    rows.sort(key=lambda x:(str(x.get("year") or ""),x["id"]),reverse=True)
    return {"total":len(rows),"items":rows[offset:offset+limit]}

class AnswerSubmission(BaseModel):
    selected: list[int] | None = None
    numerical: str | None = None

def normalize_correct(q):
    values=getattr(q,"correct_options",None) or []
    if not isinstance(values,(list,tuple)): values=[values]
    out=[]
    for v in values:
        if isinstance(v,int): out.append(v)
        elif isinstance(v,str) and v.strip().isdigit(): out.append(int(v.strip()))
        elif isinstance(v,str) and len(v.strip())==1 and v.strip().upper() in "ABCD": out.append(ord(v.strip().upper())-65)
    return sorted(set(out))

@app.post("/questions/{question_id}/check")
def check_answer(question_id:str, body:AnswerSubmission):
    q=QUESTIONS.get(question_id)
    if q is None: raise HTTPException(404,"Question not found")
    qtype=str(getattr(q,"type","")).lower()
    if qtype in ("integer","numerical","numeric","number"):
        expected=str(getattr(q,"answer", "") or "").strip()
        given=str(body.numerical or "").strip()
        try: correct=bool(expected) and float(given)==float(expected)
        except ValueError: correct=bool(expected) and given==expected
        answer=expected or None
    else:
        expected=normalize_correct(q); given=sorted(set(body.selected or []))
        correct=bool(expected) and given==expected
        answer=[chr(65+i) for i in expected] if expected else None
    return {"correct":correct,"answer":answer,
        "explanation":clean_html(getattr(q,"explanation","") or "")}

