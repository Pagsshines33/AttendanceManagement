import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "CAMS · Campus attendance", description: "College Attendance Management System" };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
