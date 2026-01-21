create database modernProfessions;

create table students(
    id serial primary key,
    name varchar(50) not null,
    grades int not null,
    birth_date date not null
);


insert into students(name, birth_date) values('nodir', '2004-03-12'),  ('ruslan', '2006-03-12');
-- 1
create or replace function get_age(birth_date date)
returns int
language plpgsql
as $$
begin
    return date_part('year', age(birth_date));
end;
$$;

select name, get_age(birth_date) as age from students;


create table courses(
    id serial primary key,
    title varchar(50) not null
);

insert into courses(title) values('node.js'),  ('react.js');


create table enrollments (
    id serial primary key,
    student_id int not null,
    course_id int not null,
    enrolled_at timestamp default now(),
    constraint fk_student foreign key (student_id) references students(id),
    constraint fk_course foreign key (course_id) references courses(id)
  
);

-- 2
create or replace function enroll_students(
    p_course_id int,
    p_student_ids int[]
)
returns void
language plpgsql
as $$
declare
    v_student_id int;
begin
    foreach v_student_id in array p_student_ids
    loop
        insert into enrollments (student_id, course_id, enrolled_at)
        values (v_student_id, p_course_id, now());
    end loop;
end;
$$;

select enroll_students(1, array[1,2]);
select * from enrollemnts;

-- 3

create table grades (
    id serial primary key,
    student_id int not null,
    course_id int not null,
    score int not null,
    constraint fk_student foreign key (student_id) references students(id),
    constraint fk_course foreign key (course_id) references courses(id)
);

insert into grades(student_id, course_id, score) values(1, 1, 50), (2, 2, 70);

create table notifications (
    id serial primary key,
    student_id int not null,
    message text not null,
    created_at timestamp
);

create or replace function notify_grade_decrease()
returns trigger
language plpgsql
as $$
begin
    if new.score < old.score then
        insert into notifications (student_id, message, created_at)
        values (
            new.student_id,
            'sizning baho pastlashdi',
            now()
        );
    end if;

    return new;
end;
$$;

create trigger trg_notify_grade_decrease
after update on grades
for each row
execute function notify_grade_decrease();


update grades set score = 70 where student_id = 1;
update grades set score = 60 where student_id = 1;

select * from notifications;

-- 4


select 
    s.id as student_id,
    s.name,
    c.id as course_id,
    c.title as course_title,
    avg(g.score)::numeric(5,2) as avg_score
from students s
cross join courses c
left join grades g
    on g.student_id = s.id
   and g.course_id = c.id
group by s.id, s.name, c.id, c.title
order by s.id, c.id;


-- 5 
create or replace function prevent_duplicate_enrollment()
returns trigger
language plpgsql
as $$
begin
    
    if exists (
        select 1
        from enrollments
        where student_id = new.student_id
          and course_id = new.course_id
    ) then
        raise exception 'talaba allaqachon shu kursga royhatdan otgan';
    end if;

    return new;  
end;
$$;

create trigger trg_prevent_duplicate_enrollment
before insert on enrollments
for each row
execute function prevent_duplicate_enrollment();

insert into enrollments(student_id, course_id) values (1, 2);


-- 1
alter table grades add column created_at timestamp default now();


create or replace function get_top_student_by_course(p_course_id int)
returns table (
    student_name varchar,
    score int,
    enrolled_at timestamp
)
language sql
as $$
    select s.name, g.score, g.created_at
    from grades g
    join students s on s.id = g.student_id
    where g.course_id = p_course_id
      and g.score = (
          select max(score)
          from grades
          where course_id = p_course_id
      );
$$;

select 
    c.title as course_title,
    t.student_name,
    t.score,
    t.enrolled_at
from get_top_student_by_course(1) t
join courses c on c.id = 1;


-- 2
create or replace function get_students_count(p_course_id int)
returns int
language sql
as $$
    select count(*) from enrollments where course_id = p_course_id;
$$;

select get_students_count(1) as student_count;

-- 3
create or replace function notify_new_student()
returns trigger
language plpgsql
as $$
begin
    insert into notifications (student_id, message, created_at)
    values (
        new.id,
        'sizning ro''yhatdan o''tishingiz muvaffaqiyatli amalga oshdi',
        now()
    );
    return new;
end;
$$;

create trigger trg_notify_new_student
after insert on students
for each row
execute function notify_new_student();


insert into students (name, birth_date) values ('jasur', '2006-04-15');
select * from notifications;
