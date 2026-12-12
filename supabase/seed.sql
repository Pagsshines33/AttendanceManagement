-- Starter academic catalog. User accounts are intentionally not seeded.
insert into public.departments(name,code) values
 ('Computer Science & Engineering','CSE'),('Electronics & Communication','ECE'),('Mechanical Engineering','ME')
on conflict(code) do nothing;
insert into public.semesters(department_id,name,academic_year,term,starts_on,ends_on)
select id,'Semester 1','2026–27',1,'2026-07-01','2026-12-31' from public.departments
on conflict(department_id,academic_year,term) do nothing;
insert into public.sections(semester_id,name,capacity)
select id,'A',60 from public.semesters on conflict(semester_id,name) do nothing;
insert into public.subjects(department_id,semester_id,section_id,code,name,credits)
select d.id,se.id,sc.id,x.code,x.name,x.credits
from public.departments d join public.semesters se on se.department_id=d.id
join public.sections sc on sc.semester_id=se.id
cross join (values('CSE101','Programming Fundamentals',4),('CSE102','Discrete Mathematics',3),('CSE103','Digital Systems',3)) as x(code,name,credits)
where d.code='CSE'
on conflict(section_id,code) do nothing;
