import { signIn, signUp } from "@/app/auth/actions";
import { GraduationCap, ShieldCheck } from "lucide-react";

export default async function LoginPage({searchParams}:{searchParams:Promise<{error?:string;message?:string}>}) {
 const params=await searchParams;
 return <main className="min-h-screen grid lg:grid-cols-[1fr_1fr] bg-white">
  <section className="hidden lg:flex relative overflow-hidden bg-[#f5f3ff] p-14 flex-col justify-between">
   <div className="flex items-center gap-3"><span className="grid h-11 w-11 place-items-center rounded-2xl bg-[#5948e9] text-white"><GraduationCap size={24}/></span><span className="text-lg font-bold">CAMS<span className="text-[#777b89]">.edu</span></span></div>
   <div className="max-w-xl"><p className="mb-4 text-xs font-bold uppercase tracking-[.25em] text-[#6555df]">A clearer view of every class</p><h1 className="text-5xl font-bold leading-tight tracking-tight">Attendance that keeps your campus in sync.</h1><p className="mt-5 max-w-md text-base leading-7 text-[#727487]">One place for faculty, students, and administrators to stay on top of the academic day.</p><div className="mt-10 flex gap-3"><span className="rounded-full border border-white bg-white/80 px-4 py-2 text-xs text-[#55586b]">75% attendance policy</span><span className="rounded-full border border-white bg-white/80 px-4 py-2 text-xs text-[#55586b]">Live insights</span></div></div>
   <div className="flex items-center gap-3 text-xs text-[#858796]"><ShieldCheck size={16}/> Secure access for your campus community</div>
  </section>
  <section className="flex items-center justify-center px-6 py-12"><div className="w-full max-w-[390px]">
   <div className="mb-8 flex items-center gap-3 lg:hidden"><span className="grid h-10 w-10 place-items-center rounded-xl bg-[#5948e9] text-white"><GraduationCap/></span><b>CAMS.edu</b></div>
   <p className="text-sm font-semibold text-[#5c4be3]">Welcome to CAMS</p><h2 className="mt-2 text-3xl font-bold">Sign in to your account</h2><p className="mt-2 text-sm text-[#898b99]">Use your campus email to continue.</p>
   {params.error&&<p className="mt-5 rounded-lg bg-red-50 p-3 text-sm text-red-700">{params.error}</p>}{params.message&&<p className="mt-5 rounded-lg bg-emerald-50 p-3 text-sm text-emerald-700">{params.message}</p>}
   <form action={signIn} className="mt-8 space-y-5"><div><label className="label">Email address</label><input className="field" name="email" type="email" autoComplete="email" placeholder="you@campus.edu" required/></div><div><label className="label">Password</label><input className="field" name="password" type="password" autoComplete="current-password" placeholder="Enter your password" required minLength={8}/></div><button className="btn w-full py-3">Sign in</button></form>
   <div className="my-7 flex items-center gap-4 text-xs text-[#a0a1ac]"><span className="h-px flex-1 bg-[#ececf1]"/>NEW TO CAMS?<span className="h-px flex-1 bg-[#ececf1]"/></div>
   <form action={signUp} className="space-y-3"><input className="field" name="full_name" placeholder="Full name" required/><input className="field" name="email" type="email" placeholder="Campus email" required/><input className="field" name="password" type="password" placeholder="Create password (8+ characters)" minLength={8} required/><button className="btn btn-light w-full py-3">Create student account</button></form>
   <p className="mt-6 text-center text-[11px] leading-5 text-[#999ba8]">New accounts are students by default. An administrator must assign faculty or admin access.</p>
  </div></section>
 </main>;
}
