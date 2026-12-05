-- Randomised JEE practice question pool for Study Arena 1v1 battles.
-- Original curated questions; these are JEE-style practice, not reproduced official PYQs.

create table if not exists public.arena_question_bank (
  question_id text primary key references public.arena_question_keys(question_id) on delete cascade,
  subject text not null check (subject in ('Mathematics','Physics','Chemistry')),
  topic text not null,
  level text not null,
  prompt text not null,
  math text not null default '',
  options jsonb not null check (jsonb_typeof(options)='array' and jsonb_array_length(options) between 2 and 6),
  explanation text not null default '',
  source_label text not null default 'Curated JEE practice · not an official PYQ',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.arena_question_bank enable row level security;
revoke all on public.arena_question_bank from public, anon, authenticated;
grant all on public.arena_question_bank to service_role;

create table if not exists public.arena_random_match_questions (
  match_id uuid not null references public.matches(id) on delete cascade,
  question_index integer not null check (question_index >= 0),
  question_id text not null references public.arena_question_keys(question_id),
  primary key (match_id, question_index),
  unique (match_id, question_id)
);
alter table public.arena_random_match_questions enable row level security;
revoke all on public.arena_random_match_questions from public, anon, authenticated;
grant all on public.arena_random_match_questions to service_role;

insert into public.arena_question_keys(question_id,correct_index,explanation,active) values
('arena-math-limits-001',0,'Using the standard limit \\(\\lim_{x\\to0}\\frac{\\sin ax}{ax}=1\\), the expression tends to \\(3/5\\).',true),
('arena-math-determinants-001',0,'For a 2 by 2 matrix, the determinant is ad − bc. Therefore, 1×4 − 2×3 = −2.',true),
('arena-math-differentiation-001',2,'Differentiate using the chain rule: \\(f'(x)=\\frac{2x}{1+x^2}\\). Substituting x = 1 gives 1.',true),
('arena-math-integration-001',1,'An antiderivative is \\(x^3+x^2+x\\). Its value from 0 to 1 is 1 + 1 + 1 = 3.',true),
('arena-math-quadratics-001',2,'Factorise: \\(x^2-5x+6=(x-2)(x-3)\\). Hence the roots are 2 and 3.',true),
('arena-math-maxima-001',1,'Complete the square: \\(y=25-(x-5)^2\\). The maximum value is 25 at x = 5.',true),
('arena-math-vectors-001',2,'The dot product is 1×2 + 2×0 + 2×1 = 4.',true),
('arena-math-probability-001',1,'The favourable ordered pairs are (2,6), (3,5), (4,4), (5,3), and (6,2). Thus the probability is 5/36.',true),
('arena-physics-work-001',2,'Work done is \\(W=Fs\\cos0^\\circ=10\\times2=20\\,\\text{J}\\).',true),
('arena-physics-capacitance-001',2,'Using Q = CV, the charge is 2 μF × 10 V = 20 μC.',true),
('arena-physics-resistance-001',2,'Resistances in series add directly: 2 + 3 = 5 Ω.',true),
('arena-physics-projectile-001',1,'At maximum height v = 0. From \\(v^2=u^2-2gh\\), h = u²/(2g) = 400/20 = 20 m.',true),
('arena-physics-kinetic-001',2,'Kinetic energy is \\(K=\\frac12mv^2=\\frac12\\times2\\times9=9\\,\\text{J}\\).',true),
('arena-physics-lens-001',3,'Using the Cartesian sign convention, u = −30 cm and f = +20 cm. From 1/f = 1/v − 1/u, 1/v = 1/20 − 1/30 = 1/60, so v = +60 cm.',true),
('arena-physics-gas-001',1,'A monoatomic ideal gas has three translational degrees of freedom. Hence U = (3/2)nRT; for one mole, U = 3RT/2.',true),
('arena-physics-circular-001',1,'Centripetal force is \\(F=mv^2/r=2\\times9/3=6\\,\\text{N}\\).',true),
('arena-chemistry-ph-001',2,'For a strong monoprotic acid, [H⁺] = 10⁻³ M. Therefore pH = −log₁₀(10⁻³) = 3.',true),
('arena-chemistry-mole-001',1,'Number of moles = given mass / molar mass = 18/18 = 1 mol.',true),
('arena-chemistry-gas-001',1,'Boyle''s law states PV = constant at fixed temperature. Doubling pressure halves the volume.',true),
('arena-chemistry-kinetics-001',2,'For a first-order reaction, \\(t_{1/2}=0.693/k\\), which does not depend on the initial concentration.',true),
('arena-chemistry-redox-001',1,'Zinc changes from oxidation state 0 to +2, so it loses electrons and is oxidised.',true),
('arena-chemistry-hybrid-001',2,'Carbon forms four equivalent sigma bonds in a tetrahedral arrangement, corresponding to sp³ hybridisation.',true),
('arena-chemistry-equilibrium-001',1,'The equilibrium constant is the product of product concentrations raised to their coefficients, divided by the corresponding reactant expression.',true),
('arena-chemistry-config-001',1,'Sodium has 11 electrons. Filling the shells gives 2, 8, 1.',true)
on conflict(question_id) do update set correct_index=excluded.correct_index, explanation=excluded.explanation, active=true;

insert into public.arena_question_bank
(question_id,subject,topic,level,prompt,math,options,explanation,source_label)
values
('arena-math-limits-001','Mathematics','Limits','JEE MAIN · EASY','Evaluate the following limit.','\\[\\lim_{x\\to 0}\\frac{\\sin 3x}{\\sin 5x}\\]','["\\\\(\\\\frac{3}{5}\\\\)","\\\\(\\\\frac{5}{3}\\\\)","\\\\(1\\\\)","\\\\(0\\\\)"]'::jsonb,'Using the standard limit \\(\\lim_{x\\to0}\\frac{\\sin ax}{ax}=1\\), the expression tends to \\(3/5\\).','Curated JEE practice · not an official PYQ'),
('arena-math-determinants-001','Mathematics','Determinants','JEE MAIN · EASY','Find the determinant of the matrix.','\\[A=\\begin{vmatrix}1&2\\\\3&4\\end{vmatrix}\\]','["\\\\(-2\\\\)","\\\\(2\\\\)","\\\\(10\\\\)","\\\\(-10\\\\)"]'::jsonb,'For a 2 by 2 matrix, the determinant is ad − bc. Therefore, 1×4 − 2×3 = −2.','Curated JEE practice · not an official PYQ'),
('arena-math-differentiation-001','Mathematics','Differentiation','JEE MAIN · EASY','Find the value of the derivative at x = 1.','\\[f(x)=\\ln(1+x^2),\\qquad f''(1)=?\\]','["\\\\(0\\\\)","\\\\(\\\\frac12\\\\)","\\\\(1\\\\)","\\\\(2\\\\)"]'::jsonb,'Differentiate using the chain rule: \\(f''(x)=\\frac{2x}{1+x^2}\\). Substituting x = 1 gives 1.','Curated JEE practice · not an official PYQ'),
('arena-math-integration-001','Mathematics','Definite Integration','JEE MAIN · EASY','Evaluate the definite integral.','\\[\\int_0^1(3x^2+2x+1)\\,dx\\]','["\\\\(2\\\\)","\\\\(3\\\\)","\\\\(4\\\\)","\\\\(5\\\\)"]'::jsonb,'An antiderivative is \\(x^3+x^2+x\\). Its value from 0 to 1 is 1 + 1 + 1 = 3.','Curated JEE practice · not an official PYQ'),
('arena-math-quadratics-001','Mathematics','Quadratic Equations','JEE MAIN · EASY','What are the roots of the quadratic equation?','\\[x^2-5x+6=0\\]','["1 and 6","−2 and −3","2 and 3","−1 and −6"]'::jsonb,'Factorise: \\(x^2-5x+6=(x-2)(x-3)\\). Hence the roots are 2 and 3.','Curated JEE practice · not an official PYQ'),
('arena-math-maxima-001','Mathematics','Maxima and Minima','JEE MAIN · MEDIUM','Find the maximum value of the expression for real x.','\\[y=x(10-x)\\]','["10","25","20","50"]'::jsonb,'Complete the square: \\(y=25-(x-5)^2\\). The maximum value is 25 at x = 5.','Curated JEE practice · not an official PYQ'),
('arena-math-vectors-001','Mathematics','Vectors','JEE MAIN · EASY','Find the dot product of the two vectors.','\\[\\vec a=\\hat i+2\\hat j+2\\hat k,\\quad \\vec b=2\\hat i+\\hat k\\]','["2","3","4","5"]'::jsonb,'The dot product is 1×2 + 2×0 + 2×1 = 4.','Curated JEE practice · not an official PYQ'),
('arena-math-probability-001','Mathematics','Probability','JEE MAIN · MEDIUM','Two fair dice are rolled. Find the probability that their sum is 8.','','["\\\\(\\\\frac{1}{6}\\\\)","\\\\(\\\\frac{5}{36}\\\\)","\\\\(\\\\frac{1}{9}\\\\)","\\\\(\\\\frac{7}{36}\\\\)"]'::jsonb,'The favourable ordered pairs are (2,6), (3,5), (4,4), (5,3), and (6,2). Thus the probability is 5/36.','Curated JEE practice · not an official PYQ'),
('arena-physics-work-001','Physics','Work, Power and Energy','JEE MAIN · EASY','A constant force of 10 N acts along the direction of displacement of 2 m. Find the work done.','','["5 J","10 J","20 J","40 J"]'::jsonb,'Work done is \\(W=Fs\\cos0^\\circ=10\\times2=20\\,\\text{J}\\).','Curated JEE practice · not an official PYQ'),
('arena-physics-capacitance-001','Physics','Electrostatics','JEE MAIN · EASY','A capacitor of capacitance 2 μF is connected to a 10 V battery. Find the charge stored.','','["5 μC","10 μC","20 μC","40 μC"]'::jsonb,'Using Q = CV, the charge is 2 μF × 10 V = 20 μC.','Curated JEE practice · not an official PYQ'),
('arena-physics-resistance-001','Physics','Current Electricity','JEE MAIN · EASY','Two resistors of 2 Ω and 3 Ω are connected in series. What is their equivalent resistance?','','["1 Ω","2.5 Ω","5 Ω","6 Ω"]'::jsonb,'Resistances in series add directly: 2 + 3 = 5 Ω.','Curated JEE practice · not an official PYQ'),
('arena-physics-projectile-001','Physics','Kinematics','JEE MAIN · MEDIUM','A projectile is launched vertically upward with speed 20 m/s. Take g = 10 m/s². Find its maximum height.','','["10 m","20 m","30 m","40 m"]'::jsonb,'At maximum height v = 0. From \\(v^2=u^2-2gh\\), h = u²/(2g) = 400/20 = 20 m.','Curated JEE practice · not an official PYQ'),
('arena-physics-kinetic-001','Physics','Work, Power and Energy','JEE MAIN · EASY','Find the kinetic energy of a 2 kg body moving with speed 3 m/s.','','["3 J","6 J","9 J","18 J"]'::jsonb,'Kinetic energy is \\(K=\\frac12mv^2=\\frac12\\times2\\times9=9\\,\\text{J}\\).','Curated JEE practice · not an official PYQ'),
('arena-physics-lens-001','Physics','Ray Optics','JEE MAIN · MEDIUM','An object is placed 30 cm in front of a convex lens of focal length 20 cm. Find the image distance.','','["12 cm","30 cm","40 cm","60 cm"]'::jsonb,'Using the Cartesian sign convention, u = −30 cm and f = +20 cm. From 1/f = 1/v − 1/u, 1/v = 1/20 − 1/30 = 1/60, so v = +60 cm.','Curated JEE practice · not an official PYQ'),
('arena-physics-gas-001','Physics','Kinetic Theory of Gases','JEE MAIN · MEDIUM','What is the internal energy of one mole of a monoatomic ideal gas at temperature T?','','["\\\\(RT\\\\)","\\\\(\\\\frac32RT\\\\)","\\\\(\\\\frac52RT\\\\)","\\\\(3RT\\\\)"]'::jsonb,'A monoatomic ideal gas has three translational degrees of freedom. Hence U = (3/2)nRT; for one mole, U = 3RT/2.','Curated JEE practice · not an official PYQ'),
('arena-physics-circular-001','Physics','Laws of Motion','JEE MAIN · MEDIUM','A body of mass 2 kg moves in a circle of radius 3 m at a constant speed of 3 m/s. Find the centripetal force.','','["3 N","6 N","9 N","18 N"]'::jsonb,'Centripetal force is \\(F=mv^2/r=2\\times9/3=6\\,\\text{N}\\).','Curated JEE practice · not an official PYQ'),
('arena-chemistry-ph-001','Chemistry','Ionic Equilibrium','JEE MAIN · EASY','Find the pH of a 0.001 M solution of a strong monoprotic acid.','','["1","2","3","4"]'::jsonb,'For a strong monoprotic acid, [H⁺] = 10⁻³ M. Therefore pH = −log₁₀(10⁻³) = 3.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-mole-001','Chemistry','Some Basic Concepts','JEE MAIN · EASY','How many moles are present in 18 g of water? (Molar mass = 18 g mol⁻¹)','','["0.5 mol","1 mol","2 mol","18 mol"]'::jsonb,'Number of moles = given mass / molar mass = 18/18 = 1 mol.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-gas-001','Chemistry','States of Matter','JEE MAIN · EASY','For a fixed amount of an ideal gas at constant temperature, what happens to volume when pressure is doubled?','','["It doubles","It becomes half","It becomes four times","It remains unchanged"]'::jsonb,'Boyle''s law states PV = constant at fixed temperature. Doubling pressure halves the volume.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-kinetics-001','Chemistry','Chemical Kinetics','JEE MAIN · MEDIUM','For a first-order reaction, the half-life is:','','["Directly proportional to initial concentration","Inversely proportional to initial concentration","Independent of initial concentration","Always zero"]'::jsonb,'For a first-order reaction, \\(t_{1/2}=0.693/k\\), which does not depend on the initial concentration.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-redox-001','Chemistry','Redox Reactions','JEE MAIN · EASY','In the reaction Zn + CuSO₄ → ZnSO₄ + Cu, which species is oxidised?','','["Cu²⁺","Zn","SO₄²⁻","Cu"]'::jsonb,'Zinc changes from oxidation state 0 to +2, so it loses electrons and is oxidised.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-hybrid-001','Chemistry','Chemical Bonding','JEE MAIN · EASY','What is the hybridisation of carbon in methane (CH₄)?','','["sp","sp²","sp³","dsp²"]'::jsonb,'Carbon forms four equivalent sigma bonds in a tetrahedral arrangement, corresponding to sp³ hybridisation.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-equilibrium-001','Chemistry','Chemical Equilibrium','JEE MAIN · EASY','For aA + bB ⇌ cC + dD, which expression represents Kc?','','["\\\\(\\\\frac{[A]^a[B]^b}{[C]^c[D]^d}\\\\)","\\\\(\\\\frac{[C]^c[D]^d}{[A]^a[B]^b}\\\\)","\\\\([A+B+C+D]\\\\)","\\\\(\\\\frac{[C]+[D]}{[A]+[B]}\\\\)"]'::jsonb,'The equilibrium constant is the product of product concentrations raised to their coefficients, divided by the corresponding reactant expression.','Curated JEE practice · not an official PYQ'),
('arena-chemistry-config-001','Chemistry','Atomic Structure','JEE MAIN · EASY','What is the electronic configuration of sodium (atomic number 11)?','','["2, 7, 2","2, 8, 1","2, 6, 3","2, 8, 2"]'::jsonb,'Sodium has 11 electrons. Filling the shells gives 2, 8, 1.','Curated JEE practice · not an official PYQ')
on conflict(question_id) do update set
 subject=excluded.subject,topic=excluded.topic,level=excluded.level,prompt=excluded.prompt,
 math=excluded.math,options=excluded.options,explanation=excluded.explanation,
 source_label=excluded.source_label,active=true;

create or replace function public.ensure_arena_random_match_questions(p_match_id uuid)
returns integer
language plpgsql security definer set search_path=public
as $$
declare
 v_uid uuid:=auth.uid();
 v_count integer;
 v_added integer;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if not exists(
  select 1 from public.matches m
  join public.match_players mp on mp.match_id=m.id
  where m.id=p_match_id and m.status='live'
    and mp.user_id=v_uid and mp.left_at is null
 ) then raise exception 'You are not an active player in this match'; end if;

 -- Serialise first-time assignment so both players always read one identical set.
 perform pg_advisory_xact_lock(hashtext(p_match_id::text));

 select count(*) into v_count
 from public.arena_random_match_questions where match_id=p_match_id;

 if v_count < 6 then
  with candidates as (
   select b.question_id
   from public.arena_question_bank b
   where b.active=true
     and not exists(
      select 1 from public.arena_random_match_questions old
      where old.match_id=p_match_id and old.question_id=b.question_id
     )
   order by random()
   limit (6-v_count)
  ),
  numbered as (
   select question_id,
    coalesce((select max(question_index)+1 from public.arena_random_match_questions where match_id=p_match_id),0)
      + row_number() over(order by random()) - 1 as question_index
   from candidates
  )
  insert into public.arena_random_match_questions(match_id,question_index,question_id)
  select p_match_id,question_index,question_id from numbered
  on conflict(match_id,question_index) do nothing;
 end if;

 select count(*) into v_count
 from public.arena_random_match_questions where match_id=p_match_id;
 return v_count;
end;
$$;
revoke all on function public.ensure_arena_random_match_questions(uuid) from public,anon;
grant execute on function public.ensure_arena_random_match_questions(uuid) to authenticated;

create or replace function public.get_arena_random_match_questions(p_match_id uuid)
returns jsonb
language plpgsql security definer set search_path=public
as $$
declare
 v_uid uuid:=auth.uid();
 v_questions jsonb;
 v_count integer;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if not exists(
  select 1 from public.matches m
  join public.match_players mp on mp.match_id=m.id
  where m.id=p_match_id and m.status='live'
    and mp.user_id=v_uid and mp.left_at is null
 ) then raise exception 'You are not an active player in this match'; end if;

 v_count:=public.ensure_arena_random_match_questions(p_match_id);
 if v_count <> 6 then raise exception 'Question bank does not contain enough active questions'; end if;

 select jsonb_agg(jsonb_build_object(
  'question_id',b.question_id,
  'subject',b.subject,
  'topic',b.topic,
  'level',b.level,
  'prompt',b.prompt,
  'math',b.math,
  'options',b.options,
  'source_label',b.source_label
 ) order by mq.question_index)
 into v_questions
 from public.arena_random_match_questions mq
 join public.arena_question_bank b on b.question_id=mq.question_id
 where mq.match_id=p_match_id and b.active=true;

 if jsonb_array_length(coalesce(v_questions,'[]'::jsonb)) <> 6 then
  raise exception 'Could not load the complete match question set'; end if;
 return jsonb_build_object('questions',v_questions);
end;
$$;
revoke all on function public.get_arena_random_match_questions(uuid) from public,anon;
grant execute on function public.get_arena_random_match_questions(uuid) to authenticated;

-- The existing submit_arena_answer and finish_arena_match RPCs continue to
-- validate against arena_question_keys and the per-match assignments above.

create or replace function public.submit_arena_random_answer(
 p_match_id uuid,p_question_index integer,p_selected_index integer
)
returns jsonb language plpgsql security definer set search_path=public as $$
declare
 v_uid uuid:=auth.uid(); v_question_id text; v_correct_index integer;
 v_is_correct boolean; v_explanation text;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if p_question_index < 0 or p_selected_index < 0 or p_selected_index > 5 then
  raise exception 'Invalid question or option'; end if;
 if not exists(
  select 1 from public.matches m join public.match_players mp on mp.match_id=m.id
  where m.id=p_match_id and m.status='live' and mp.user_id=v_uid and mp.left_at is null
 ) then raise exception 'You are not an active player in this match'; end if;
 if exists(select 1 from public.match_history h where h.match_id=p_match_id and h.user_id=v_uid) then
  raise exception 'You have already submitted this match'; end if;
 perform public.ensure_arena_random_match_questions(p_match_id);
 select mq.question_id,k.correct_index,k.explanation
 into v_question_id,v_correct_index,v_explanation
 from public.arena_random_match_questions mq
 join public.arena_question_keys k on k.question_id=mq.question_id
 where mq.match_id=p_match_id and mq.question_index=p_question_index and k.active=true;
 if v_question_id is null then raise exception 'Question is not assigned to this match'; end if;
 v_is_correct:=(p_selected_index=v_correct_index);
 insert into public.match_answers(match_id,user_id,question_index,selected_index,correct,answered_at)
 values(p_match_id,v_uid,p_question_index,p_selected_index,v_is_correct,now())
 on conflict(match_id,user_id,question_index) do nothing;
 if not found then raise exception 'You have already answered this question'; end if;
 return jsonb_build_object('accepted',true,'correct',v_is_correct,'correct_index',v_correct_index,'explanation',v_explanation);
end;
$$;
revoke all on function public.submit_arena_random_answer(uuid,integer,integer) from public,anon;
grant execute on function public.submit_arena_random_answer(uuid,integer,integer) to authenticated;

create or replace function public.finish_arena_random_match(p_match_id uuid,p_items jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare
 v_uid uuid:=auth.uid(); v_opponent uuid; v_opponent_name text;
 v_correct integer; v_answered integer; v_total integer; v_opp_score integer;
 v_result text; v_items jsonb;
begin
 if v_uid is null then raise exception 'Sign in is required'; end if;
 if jsonb_typeof(p_items) <> 'array' then raise exception 'Invalid match review'; end if;
 if not exists(
  select 1 from public.matches m join public.match_players mp on mp.match_id=m.id
  where m.id=p_match_id and mp.user_id=v_uid and m.status in ('live','completed')
 ) then raise exception 'You are not a participant in this match'; end if;
 if not exists(select 1 from public.arena_random_match_questions where match_id=p_match_id) then
  perform public.ensure_arena_random_match_questions(p_match_id);
 end if;
 select mp.user_id,mp.display_name into v_opponent,v_opponent_name
 from public.match_players mp where mp.match_id=p_match_id and mp.user_id<>v_uid limit 1;
 select count(*) filter(where a.correct),count(a.question_index)
 into v_correct,v_answered
 from public.match_answers a where a.match_id=p_match_id and a.user_id=v_uid;
 select count(*) filter(where a.correct) into v_opp_score
 from public.match_answers a where a.match_id=p_match_id and a.user_id=v_opponent;
 select count(*) into v_total from public.arena_random_match_questions where match_id=p_match_id;
 select coalesce(jsonb_agg(
   jsonb_set(
    jsonb_set(e.item,'{correctIndex}',to_jsonb(k.correct_index),true),
    '{selectedIndex}',coalesce(to_jsonb(a.selected_index),'null'::jsonb),true
   ) order by e.ord
 ),'[]'::jsonb)
 into v_items
 from jsonb_array_elements(p_items) with ordinality e(item,ord)
 join public.arena_random_match_questions mq
  on mq.match_id=p_match_id and mq.question_index=(e.ord-1)::integer
 join public.arena_question_keys k on k.question_id=mq.question_id
 left join public.match_answers a
  on a.match_id=p_match_id and a.user_id=v_uid and a.question_index=mq.question_index;
 v_result:=case when coalesce(v_correct,0)>coalesce(v_opp_score,0) then 'win'
  when coalesce(v_correct,0)<coalesce(v_opp_score,0) then 'loss' else 'draw' end;
 insert into public.match_history(match_id,user_id,opponent_name,opponent_score,correct,answered,total,items,result)
 select p_match_id,v_uid,coalesce(v_opponent_name,'Opponent'),coalesce(v_opp_score,0),
  coalesce(v_correct,0),coalesce(v_answered,0),coalesce(v_total,0),v_items,v_result
 where not exists(select 1 from public.match_history h where h.match_id=p_match_id and h.user_id=v_uid);
 update public.matches set status='completed' where id=p_match_id
 and (select count(*) from public.match_history h where h.match_id=p_match_id)>=2;
 return jsonb_build_object('saved',true,'correct',coalesce(v_correct,0),'answered',coalesce(v_answered,0),
  'total',coalesce(v_total,0),'opponent_score',coalesce(v_opp_score,0),'result',v_result,'items',v_items);
end;
$$;
revoke all on function public.finish_arena_random_match(uuid,jsonb) from public,anon;
grant execute on function public.finish_arena_random_match(uuid,jsonb) to authenticated;

-- Keep the legacy starter-question RPCs intact during the rollout. The new frontend
-- exclusively uses the *_random_* RPCs above, so old cached tabs keep their old flow.
