export type Role = "admin" | "faculty" | "student";
export type Profile = { id: string; full_name: string; email: string; role: Role; student_number: string | null; employee_number: string | null };
export type Subject = { id: string; code: string; name: string; credits: number; department_id?: string; semester_id?: string; section_id?: string };
