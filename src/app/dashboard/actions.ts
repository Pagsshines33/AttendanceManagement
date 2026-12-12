"use server";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

async function requireRole(roles:string[]) {
 const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser();
 if(!user) redirect("/login");
 const {data:profile,error}=await supabase.from("profiles").select("role").eq("id",user.id).single();
 if(error || !profile || !roles.includes(profile.role)) throw new Error("You do not have permission to perform this action.");
 return {supabase,user};
}
export async function markAttendance(formData:FormData) {
 const {supabase,user}=await requireRole(["faculty","admin"]);
 const subjectId=String(formData.get("subject_id")), date=String(formData.get("attendance_date"));
 let rows:{student_id:string;status:"present"|"absent"|"late";notes?:string}[];
 try { rows=JSON.parse(String(formData.get("records"))); } catch { throw new Error("Attendance data is invalid."); }
 if(!subjectId || !/^\d{4}-\d{2}-\d{2}$/.test(date) || !Array.isArray(rows) || rows.length>300) throw new Error("Attendance session is invalid.");
 const payload=rows.map(r=>({subject_id:subjectId,student_id:r.student_id,attendance_date:date,status:r.status,notes:r.notes||null,marked_by:user.id}));
 const {error}=await supabase.from("attendance").upsert(payload,{onConflict:"subject_id,student_id,attendance_date"});
 if(error) throw new Error(error.message);
 revalidatePath("/dashboard");
}
export async function getAttendanceForDate(subjectId:string,date:string) {
 const {supabase}=await requireRole(["faculty","admin"]);
 const {data,error}=await supabase.from("attendance").select("student_id,status").eq("subject_id",subjectId).eq("attendance_date",date);
 if(error)throw new Error(error.message);
 return Object.fromEntries((data||[]).map(row=>[row.student_id,row.status]));
}
export async function manageCatalog(formData:FormData) {
 const {supabase}=await requireRole(["admin"]);
 const entity=String(formData.get("entity")); const mode=String(formData.get("mode")||"create"); const id=String(formData.get("id")||"");
 const read=(key:string)=>String(formData.get(key)||"").trim();
 let table:string, payload:Record<string,unknown>={};
 switch(entity) {
  case "department": table="departments"; payload={name:read("name"),code:read("code").toUpperCase()}; break;
  case "semester": table="semesters"; payload={department_id:read("department_id"),name:read("name"),academic_year:read("academic_year"),term:Number(read("term")),starts_on:read("starts_on"),ends_on:read("ends_on")}; break;
  case "section": table="sections"; payload={semester_id:read("semester_id"),name:read("name"),capacity:Number(read("capacity")||60)}; break;
  case "subject": table="subjects"; payload={department_id:read("department_id"),semester_id:read("semester_id"),section_id:read("section_id"),code:read("code").toUpperCase(),name:read("name"),credits:Number(read("credits")||3)}; break;
  case "enrollment": table="enrollments"; payload={student_id:read("student_id"),section_id:read("section_id")}; break;
  case "assignment": table="faculty_assignments"; payload={faculty_id:read("faculty_id"),subject_id:read("subject_id")}; break;
  case "profile": table="profiles"; payload={full_name:read("full_name"),role:read("role"),student_number:read("student_number")||null,employee_number:read("employee_number")||null}; break;
  default: throw new Error("Unknown catalog type.");
 }
 const query=supabase.from(table);
 const result=mode==="delete" ? await query.delete().eq("id",id) : mode==="update" ? await query.update(payload).eq("id",id) : await query.insert(payload);
 if(result.error) throw new Error(result.error.message);
 revalidatePath("/dashboard");
}
