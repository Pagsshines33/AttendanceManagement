-- CAMS initial schema. Apply this file in the Supabase SQL Editor.
create extension if not exists pgcrypto;
create type public.app_role as enum ('admin','faculty','student');
create type public.attendance_status as enum ('present','absent','late');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null unique,
  role public.app_role not null default 'student',
  student_number text unique,
  employee_number text unique,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.departments (
 id uuid primary key default gen_random_uuid(), name text not null unique, code text not null unique,
 created_at timestamptz not null default now()
);
create table public.semesters (
 id uuid primary key default gen_random_uuid(), department_id uuid not null references public.departments(id) on delete cascade,
 name text not null, academic_year text not null, term smallint not null check(term between 1 and 2),
 starts_on date not null, ends_on date not null check(ends_on > starts_on),
 unique(department_id, academic_year, term)
);
create table public.sections (
 id uuid primary key default gen_random_uuid(), semester_id uuid not null references public.semesters(id) on delete cascade,
 name text not null, capacity integer not null default 60 check(capacity > 0), unique(semester_id,name)
);
create table public.subjects (
 id uuid primary key default gen_random_uuid(), department_id uuid not null references public.departments(id) on delete cascade,
 semester_id uuid not null references public.semesters(id) on delete cascade,
 section_id uuid not null references public.sections(id) on delete cascade,
 code text not null, name text not null, credits smallint not null default 3 check(credits between 1 and 8),
 unique(section_id,code)
);
create table public.enrollments (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references public.profiles(id) on delete cascade,
 section_id uuid not null references public.sections(id) on delete cascade, enrolled_at timestamptz not null default now(),
 unique(student_id,section_id)
);
create table public.faculty_assignments (
 id uuid primary key default gen_random_uuid(), faculty_id uuid not null references public.profiles(id) on delete cascade,
 subject_id uuid not null references public.subjects(id) on delete cascade, assigned_at timestamptz not null default now(),
 unique(faculty_id,subject_id)
);
create table public.attendance (
 id uuid primary key default gen_random_uuid(), subject_id uuid not null references public.subjects(id) on delete cascade,
 student_id uuid not null references public.profiles(id) on delete cascade,
 attendance_date date not null, status public.attendance_status not null,
 marked_by uuid not null references public.profiles(id), notes text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(subject_id,student_id,attendance_date)
);
create table public.audit_logs (
 id bigint generated always as identity primary key, actor_id uuid references public.profiles(id) on delete set null,
 action text not null, table_name text not null, record_id text, old_data jsonb, new_data jsonb,
 created_at timestamptz not null default now()
);
create function public.touch_updated_at() returns trigger language plpgsql set search_path=public as $$ begin new.updated_at=now(); return new; end; $$;
create trigger profiles_touch_updated_at before update on public.profiles for each row execute function public.touch_updated_at();
create trigger attendance_touch_updated_at before update on public.attendance for each row execute function public.touch_updated_at();
-- Keep the catalog tree internally consistent and prevent over-enrollment.
create function public.validate_academic_tree() returns trigger language plpgsql set search_path=public as $$
declare expected_department uuid; expected_semester uuid; current_size integer;
begin
 if tg_table_name='sections' then
   if tg_op='UPDATE' and new.semester_id is distinct from old.semester_id and exists(select 1 from public.subjects where section_id=old.id) then raise exception 'Move or update this section’s subjects before changing its semester'; end if;
   if new.capacity < (select count(*) from public.enrollments where section_id=new.id) then raise exception 'Capacity cannot be lower than current enrollment'; end if;
   return new;
 elsif tg_table_name='semesters' then
   if new.department_id is distinct from old.department_id and exists(select 1 from public.subjects where semester_id=old.id) then raise exception 'A semester with subjects cannot be moved to another department'; end if;
   return new;
 elsif tg_table_name='subjects' then
   select department_id into expected_department from public.semesters where id=new.semester_id;
   if expected_department is distinct from new.department_id or not exists(select 1 from public.sections where id=new.section_id and semester_id=new.semester_id) then
     raise exception 'Subject department, semester, and section must match the academic hierarchy';
   end if;
 elsif tg_table_name='enrollments' then
   select capacity into current_size from public.sections where id=new.section_id for update;
   if tg_op='INSERT' and (select count(*) from public.enrollments where section_id=new.section_id)>=current_size then raise exception 'Section capacity has been reached'; end if;
 end if;
 return new;
end; $$;
create trigger validate_subject_tree before insert or update on public.subjects for each row execute function public.validate_academic_tree();
create trigger validate_enrollment_capacity before insert on public.enrollments for each row execute function public.validate_academic_tree();
create trigger validate_section_capacity before insert or update on public.sections for each row execute function public.validate_academic_tree();
create trigger validate_semester_department before update on public.semesters for each row execute function public.validate_academic_tree();
create index attendance_student_subject_idx on public.attendance(student_id,subject_id,attendance_date desc);
create index attendance_subject_date_idx on public.attendance(subject_id,attendance_date desc);
create index enrollment_section_idx on public.enrollments(section_id);
create index assignment_faculty_idx on public.faculty_assignments(faculty_id);

create function public.current_role() returns public.app_role language sql stable security definer set search_path=public as $$ select role from public.profiles where id=auth.uid() $$;
create function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$ select coalesce(public.current_role()='admin',false) $$;
create function public.can_teach(p_subject uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.faculty_assignments where faculty_id=auth.uid() and subject_id=p_subject) $$;
create function public.is_enrolled(p_student uuid,p_subject uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.enrollments e join public.subjects s on s.section_id=e.section_id where e.student_id=p_student and s.id=p_subject) $$;

create function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,full_name,email,role,student_number,employee_number)
 values(new.id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email,'@',1)), new.email,
   'student', null, null);
 return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create function public.log_row_change() returns trigger language plpgsql security definer set search_path=public as $$
declare oldj jsonb; newj jsonb; rid text;
begin
 if tg_op <> 'INSERT' then oldj=to_jsonb(old); rid=old.id::text; end if;
 if tg_op <> 'DELETE' then newj=to_jsonb(new); rid=coalesce(new.id::text,rid); end if;
 insert into public.audit_logs(actor_id,action,table_name,record_id,old_data,new_data)
 values(auth.uid(),tg_op,tg_table_name,rid,oldj,newj);
 return coalesce(new,old);
end; $$;
do $$ declare t text; begin foreach t in array array['departments','semesters','sections','subjects','enrollments','faculty_assignments','attendance'] loop
 execute format('create trigger audit_%I after insert or update or delete on public.%I for each row execute function public.log_row_change()',t,t);
 end loop; end $$;

alter table public.profiles enable row level security;
alter table public.departments enable row level security;
alter table public.semesters enable row level security;
alter table public.sections enable row level security;
alter table public.subjects enable row level security;
alter table public.enrollments enable row level security;
alter table public.faculty_assignments enable row level security;
alter table public.attendance enable row level security;
alter table public.audit_logs enable row level security;

create policy "profiles view self class roster and admins" on public.profiles for select using (id=auth.uid() or public.is_admin() or exists(select 1 from public.enrollments e join public.subjects s on s.section_id=e.section_id join public.faculty_assignments f on f.subject_id=s.id where e.student_id=profiles.id and f.faculty_id=auth.uid()));
create policy "admin manages profiles" on public.profiles for all using(public.is_admin()) with check(public.is_admin());
create policy "users update own safe profile" on public.profiles for update using(id=auth.uid()) with check(id=auth.uid() and role=public.current_role());
create policy "authenticated users read academic catalog" on public.departments for select to authenticated using(true);
create policy "admin manages departments" on public.departments for all using(public.is_admin()) with check(public.is_admin());
create policy "authenticated read semesters" on public.semesters for select to authenticated using(true);
create policy "admin manages semesters" on public.semesters for all using(public.is_admin()) with check(public.is_admin());
create policy "authenticated read sections" on public.sections for select to authenticated using(true);
create policy "admin manages sections" on public.sections for all using(public.is_admin()) with check(public.is_admin());
create policy "authenticated read subjects" on public.subjects for select to authenticated using(true);
create policy "admin manages subjects" on public.subjects for all using(public.is_admin()) with check(public.is_admin());
create policy "enrollment visibility" on public.enrollments for select using(student_id=auth.uid() or public.is_admin() or exists(select 1 from public.subjects s join public.faculty_assignments f on f.subject_id=s.id where s.section_id=enrollments.section_id and f.faculty_id=auth.uid()));
create policy "admin manages enrollments" on public.enrollments for all using(public.is_admin()) with check(public.is_admin());
create policy "assignment visibility" on public.faculty_assignments for select using(faculty_id=auth.uid() or public.is_admin());
create policy "admin manages assignments" on public.faculty_assignments for all using(public.is_admin()) with check(public.is_admin());
create policy "attendance visibility" on public.attendance for select using(student_id=auth.uid() or public.can_teach(subject_id) or public.is_admin());
create policy "assigned faculty marks attendance" on public.attendance for insert with check((public.can_teach(subject_id) or public.is_admin()) and marked_by=auth.uid() and public.is_enrolled(student_id,subject_id));
create policy "assigned faculty edits attendance" on public.attendance for update using(public.can_teach(subject_id) or public.is_admin()) with check((public.can_teach(subject_id) or public.is_admin()) and marked_by=auth.uid() and public.is_enrolled(student_id,subject_id));
create policy "admin deletes attendance" on public.attendance for delete using(public.is_admin());
create policy "admin views audit log" on public.audit_logs for select using(public.is_admin());

grant usage on schema public to authenticated;
grant select,insert,update,delete on public.profiles, public.departments, public.semesters, public.sections, public.subjects, public.enrollments, public.faculty_assignments, public.attendance to authenticated;
grant select on public.audit_logs to authenticated;
grant usage,select on sequence public.audit_logs_id_seq to authenticated;
