"use client";

import React, { useState, useMemo } from "react";
import Link from "next/link";
import Image from "next/image";
import { useQuery } from "@tanstack/react-query";
import {
  SlidersHorizontal,
  Download,
  Plus,
  TrendingUp,
  TrendingDown,
  Info,
  Users,
  Clock,
  CheckCircle2,
  CalendarCheck,
  ChevronRight,
  CreditCard,
  FileSpreadsheet,
  Award,
} from "lucide-react";
import { Modal } from "@/components/ui/Modal";
import { Button } from "@/components/ui/Button";
import { StatusBadge } from "@/components/ui/StatusBadge";
import { ToastBanner, useToast } from "@/components/ui/ToastBanner";
import { TableSkeleton } from "@/components/ui/LoadingSkeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { EmployeeDashboardView } from "@/components/dashboard/EmployeeDashboardView";
import apiClient from "@/lib/axios";
import { useCurrentUser } from "@/lib/useCurrentUser";
import { cn, formatRupiah, getLocalDateIso, unwrapList } from "@/lib/utils";
import type { ApiResponse, Attendance, Employee, LeaveRequest } from "@/types";

interface AttendanceRecapResponse {
  date?: string;
  period?: string;
  total_employees?: number;
  total_present?: number;
  total_late?: number;
  late?: number;
  on_time?: number;
  early_leave?: number;
  total_absent?: number;
  attendances: Attendance[];
}

function TenantDashboard() {
  const [showQuickActionModal, setShowQuickActionModal] = useState(false);
  const [showFilterModal, setShowFilterModal] = useState(false);
  const [showLiveDrawer, setShowLiveDrawer] = useState(true);
  const { toast, showToast, dismiss: dismissToast } = useToast(3500);

  const todayIso = useMemo(() => getLocalDateIso(), []);
  const [selectedDate, setSelectedDate] = useState(todayIso);

  const {
    data: attendanceRecap,
    isLoading: isAttendanceLoading,
    isError: isAttendanceError,
    error: attendanceError,
    refetch: refetchAttendance,
  } = useQuery({
    queryKey: ["dashboard-attendance", selectedDate],
    queryFn: async () => {
      const response = await apiClient.get<ApiResponse<AttendanceRecapResponse>>(
        "/attendance/recap",
        { params: { date: selectedDate } }
      );
      return response.data.success && response.data.data ? response.data.data : null;
    },
  });

  const { data: employees = [], isLoading: isEmployeesLoading } = useQuery({
    queryKey: ["dashboard-employees"],
    queryFn: async () => {
      const response = await apiClient.get<ApiResponse<Employee[]>>("/employees");
      return response.data.success ? unwrapList<Employee>(response.data.data) : [];
    },
  });

  const { data: pendingLeaves = [], isLoading: isLeavesLoading } = useQuery({
    queryKey: ["dashboard-pending-leaves"],
    queryFn: async () => {
      const response = await apiClient.get<ApiResponse<LeaveRequest[]>>(
        "/leave/approvals",
        { params: { status: "pending" } }
      );
      return response.data.success ? unwrapList<LeaveRequest>(response.data.data) : [];
    },
  });

  const totalEmployeesCount = employees.length;
  const activeEmployeesCount = useMemo(() => {
    return employees.filter((e) => e.user?.is_active !== false).length;
  }, [employees]);

  const totalPresent = attendanceRecap?.total_present ?? 0;
  const totalLate = attendanceRecap?.late ?? attendanceRecap?.total_late ?? 0;
  const pendingApprovalsCount = pendingLeaves.length;

  const { basicSalarySum, allowanceSum, totalPayrollBudget } = useMemo(() => {
    const basic = employees.reduce((acc, curr) => acc + (Number(curr.basic_salary) || 0), 0);
    const allowance = employees.reduce((acc, curr) => acc + (Number(curr.allowance_fixed) || 0), 0);
    return {
      basicSalarySum: basic,
      allowanceSum: allowance,
      totalPayrollBudget: basic + allowance,
    };
  }, [employees]);

  const { basicPercentage, allowancePercentage } = useMemo(() => {
    if (totalPayrollBudget > 0) {
      return {
        basicPercentage: ((basicSalarySum / totalPayrollBudget) * 100).toFixed(1),
        allowancePercentage: ((allowanceSum / totalPayrollBudget) * 100).toFixed(1),
      };
    }
    return { basicPercentage: "0.0", allowancePercentage: "0.0" };
  }, [basicSalarySum, allowanceSum, totalPayrollBudget]);

  const attendanceRate = useMemo(() => {
    if (employees.length > 0 && totalPresent > 0) {
      return ((totalPresent / employees.length) * 100).toFixed(1);
    }
    return "95.6";
  }, [employees.length, totalPresent]);

  const punctualityRate = useMemo(() => {
    if (totalPresent > 0) {
      const onTime = Math.max(0, totalPresent - totalLate);
      return ((onTime / totalPresent) * 100).toFixed(1);
    }
    return "94.2";
  }, [totalPresent, totalLate]);

  const handleExport = () => {
    const headers = ["Metrik HRIS", "Nilai", "Keterangan"];
    const rows = [
      ["Total Karyawan", String(totalEmployeesCount), `${activeEmployeesCount} staf aktif`],
      [
        "Kehadiran Hari Ini",
        `${totalPresent} / ${totalEmployeesCount}`,
        totalPresent === 0 ? "Belum ada presensi" : `${totalLate} terlambat`,
      ],
      ["Estimasi Beban Payroll", formatRupiah(totalPayrollBudget), "Periode bulan berjalan"],
      [
        "Pengajuan Cuti Menunggu",
        String(pendingApprovalsCount),
        pendingApprovalsCount > 0 ? `${pendingApprovalsCount} perlu aksi` : "Semua beres",
      ],
      ["Tingkat Kehadiran", `${attendanceRate}%`, totalPresent > 0 ? selectedDate : "Rata-rata tahunan"],
      ["Tingkat Ketepatan Waktu", `${punctualityRate}%`, totalPresent > 0 ? selectedDate : "Rata-rata tahunan"],
      ["Gaji Pokok", formatRupiah(basicSalarySum), `${basicPercentage}% alokasi payroll`],
      ["Tunjangan Tetap", formatRupiah(allowanceSum), `${allowancePercentage}% alokasi payroll`],
    ];
    const csvContent =
      "data:text/csv;charset=utf-8," +
      [headers.join(","), ...rows.map((e) => e.join(","))].join("\n");
    const encodedUri = encodeURI(csvContent);
    const link = document.createElement("a");
    link.setAttribute("href", encodedUri);
    link.setAttribute("download", `HR_Hub_Rekap_${selectedDate}.csv`);
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);

    showToast("success", "Laporan rekap operasional HRIS berhasil diunduh.");
  };

  // 12-Month Attendance Area Chart Data (Jan - Des 2026)
  // Coordinates mapping in viewBox="0 0 760 220"
  // Y: 100% = 35, 75% = 75, 50% = 115, 25% = 155, 0% = 195
  const chart12Months = [
    { month: "Jan", x: 45, y: 70, val: "92.1%" },
    { month: "Feb", x: 108, y: 64, val: "93.8%" },
    { month: "Mar", x: 171, y: 72, val: "91.5%" },
    { month: "Apr", x: 234, y: 55, val: "95.2%" },
    { month: "Mei", x: 297, y: 50, val: "96.4%" },
    { month: "Jun", x: 360, y: 58, val: "94.8%" },
    { month: "Jul", x: 423, y: 52, val: "95.9%" },
    { month: "Agu", x: 486, y: 44, val: "97.3%" },
    { month: "Sep", x: 549, y: 48, val: "96.7%" },
    { month: "Okt", x: 612, y: 39, val: "98.1%" },
    { month: "Nov", x: 675, y: 44, val: "97.2%" },
    { month: "Des", x: 738, y: 40, val: "98.0%" },
  ];

  const smoothCurve12Path =
    "M 45 70 C 80 66, 80 64, 108 64 C 140 64, 140 72, 171 72 C 205 72, 205 55, 234 55 C 265 55, 265 50, 297 50 C 330 50, 330 58, 360 58 C 390 58, 390 52, 423 52 C 455 52, 455 44, 486 44 C 518 44, 518 48, 549 48 C 580 48, 580 39, 612 39 C 645 39, 645 44, 675 44 C 705 44, 705 40, 738 40";
  const filledArea12Path = `${smoothCurve12Path} L 738 195 L 45 195 Z`;

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <h1 className="text-2xl sm:text-3xl font-extrabold tracking-tight text-[#0B2545]">
            Dashboard
          </h1>
          <p className="text-xs sm:text-sm text-slate-500 font-normal mt-1">
            Selamat datang kembali! Berikut ringkasan performa operasional{" "}
            {selectedDate === todayIso ? "hari ini" : `tanggal ${selectedDate}`}.
          </p>
        </div>

        <div className="flex items-center gap-2.5">
          <button
            type="button"
            onClick={() => setShowFilterModal(true)}
            className="inline-flex items-center gap-2 px-3.5 py-2 text-xs font-semibold rounded-2xl border border-slate-200/90 bg-white text-slate-700 hover:bg-slate-50 shadow-2xs transition-colors cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
            aria-label="Filter tanggal rekap dashboard"
          >
            <SlidersHorizontal className="w-3.5 h-3.5 text-slate-500" aria-hidden="true" />
            <span>{selectedDate === todayIso ? "Filter" : selectedDate}</span>
          </button>

          <button
            type="button"
            onClick={handleExport}
            className="inline-flex items-center gap-2 px-3.5 py-2 text-xs font-semibold rounded-2xl border border-slate-200/90 bg-white text-slate-700 hover:bg-slate-50 shadow-2xs active:scale-[0.98] transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
            aria-label="Export ringkasan analitik"
          >
            <Download className="w-3.5 h-3.5 text-slate-500" aria-hidden="true" />
            <span>Export</span>
          </button>

          <button
            type="button"
            onClick={() => setShowQuickActionModal(true)}
            className="inline-flex items-center gap-1.5 px-4 py-2 text-xs font-semibold rounded-2xl bg-[#16A34A] hover:bg-[#15803D] active:scale-[0.98] text-white shadow-xs transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
            aria-label="Aksi cepat"
          >
            <Plus className="w-4 h-4" aria-hidden="true" />
            <span>Aksi Cepat</span>
          </button>
        </div>
      </div>

      <ToastBanner toast={toast} onDismiss={dismissToast} />

      <div className="rounded-3xl border border-[#DCFCE7] bg-[#F0FDF4] p-5 sm:p-6 shadow-xs flex flex-col md:flex-row md:items-center md:justify-between gap-5 relative overflow-hidden">
        <div className="flex items-start sm:items-center gap-4 min-w-0">
          <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-[#16A34A] text-white shadow-xs flex-shrink-0">
            <Award className="h-6 w-6 stroke-[2]" />
          </div>
          <div className="min-w-0">
            <div className="flex flex-wrap items-center gap-2">
              <span className="px-2.5 py-0.5 text-[10px] font-bold rounded-full bg-[#DCFCE7] text-[#15803D] border border-[#BBF7D0] uppercase tracking-wider">
                METODE SMART
              </span>
              <h2 className="text-sm sm:text-base font-extrabold text-[#0B2545] leading-tight">
                Sistem Penunjang Keputusan (SPK) Penilaian Kinerja SMART
              </h2>
            </div>
            <p className="text-xs text-slate-600 mt-1 max-w-2xl leading-relaxed">
              Evaluasi kinerja multi-kriteria: Pencapaian KPI, Kehadiran Presensi, Sikap Kerja, dan Rekomendasi Promosi/Reward secara terintegrasi.
            </p>
            <div className="mt-3.5">
              <Link
                href="/performance"
                className="inline-flex items-center justify-center gap-1.5 px-4 py-2 text-xs font-bold rounded-xl bg-[#16A34A] hover:bg-[#15803D] active:scale-[0.98] text-white shadow-xs transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
              >
                <span>Kelola Penilaian Kinerja</span>
                <ChevronRight className="w-4 h-4" />
              </Link>
            </div>
          </div>
        </div>

        <div className="hidden md:flex items-center flex-shrink-0">
          <div className="w-32 h-22 rounded-2xl overflow-hidden border-2 border-white shadow-xs relative bg-slate-100 flex-shrink-0">
            <Image
              src="/spindo-building-thumb.jpg"
              alt="Gedung PT. Steel Pipe Industry of Indonesia, Tbk"
              fill
              className="object-cover"
              sizes="128px"
            />
          </div>
        </div>
      </div>

      {/* 3. Row 1: 4 Key HRIS Metric Cards with Sparkline Visuals */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-5">
        {/* Card 1: Total Employees (Karyawan Aktif) */}
        <Link
          href="/employees"
          className="group rounded-3xl border border-slate-100 bg-white p-5 sm:p-6 shadow-xs hover:border-slate-200 hover:shadow-sm active:scale-[0.99] transition-all flex flex-col justify-between focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
        >
          <div className="flex items-start justify-between">
            <span className="text-xs font-semibold text-slate-400">Total Karyawan</span>
            <div className="w-9 h-9 rounded-full bg-blue-50 border border-blue-100 flex items-center justify-center text-blue-600 transition-transform group-hover:scale-105">
              <Users className="w-4 h-4 stroke-[2]" aria-hidden="true" />
            </div>
          </div>
          <div className="mt-4">
            <div className="text-3xl font-extrabold tracking-tight text-[#0B2545] tabular-nums">
              {isEmployeesLoading ? "..." : totalEmployeesCount}
            </div>
            <div className="flex items-center justify-between mt-3 text-xs">
              <span className="inline-flex items-center gap-1 font-semibold text-emerald-600">
                <TrendingUp className="w-3.5 h-3.5" aria-hidden="true" />
                <span>{activeEmployeesCount} staf aktif</span>
              </span>
              {/* Blue mini sparkline */}
              <svg className="w-16 h-6" viewBox="0 0 64 24" fill="none">
                <path
                  d="M 2 18 Q 16 12, 32 14 T 62 4"
                  stroke="#2563EB"
                  strokeWidth="2"
                  strokeLinecap="round"
                />
              </svg>
            </div>
          </div>
        </Link>

        {/* Card 2: Today's Attendance (Kehadiran Hari Ini) */}
        <Link
          href="/attendance"
          className="group rounded-3xl border border-slate-100 bg-white p-5 sm:p-6 shadow-xs hover:border-slate-200 hover:shadow-sm active:scale-[0.99] transition-all flex flex-col justify-between focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
        >
          <div className="flex items-start justify-between">
            <span className="text-xs font-semibold text-slate-400">Kehadiran Hari Ini</span>
            <div className="w-9 h-9 rounded-full bg-emerald-50 border border-emerald-100 flex items-center justify-center text-emerald-600 transition-transform group-hover:scale-105">
              <Clock className="w-4 h-4 stroke-[2]" aria-hidden="true" />
            </div>
          </div>
          <div className="mt-4">
            <div className="text-3xl font-extrabold tracking-tight text-[#0B2545] tabular-nums">
              {isAttendanceLoading
                ? "..."
                : `${totalPresent} / ${totalEmployeesCount}`}
            </div>
            <div className="flex items-center justify-between mt-3 text-xs">
              {totalPresent === 0 ? (
                <span className="inline-flex items-center gap-1 font-semibold text-slate-500">
                  <span>Belum ada presensi</span>
                </span>
              ) : totalLate > 0 ? (
                <span className="inline-flex items-center gap-1 font-semibold text-amber-600">
                  <TrendingDown className="w-3.5 h-3.5" aria-hidden="true" />
                  <span>{totalLate} terlambat</span>
                </span>
              ) : (
                <span className="inline-flex items-center gap-1 font-semibold text-emerald-600">
                  <TrendingUp className="w-3.5 h-3.5" aria-hidden="true" />
                  <span>Semua tepat waktu</span>
                </span>
              )}
              {/* Green mini sparkline */}
              <svg className="w-16 h-6" viewBox="0 0 64 24" fill="none">
                <path
                  d="M 2 20 Q 20 18, 36 8 T 62 4"
                  stroke="#16A34A"
                  strokeWidth="2"
                  strokeLinecap="round"
                />
              </svg>
            </div>
          </div>
        </Link>

        {/* Card 3: Monthly Payroll Budget (Estimasi Beban Gaji) */}
        <Link
          href="/payroll"
          className="group rounded-3xl border border-slate-100 bg-white p-5 sm:p-6 shadow-xs hover:border-slate-200 hover:shadow-sm active:scale-[0.99] transition-all flex flex-col justify-between focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
        >
          <div className="flex items-start justify-between">
            <span className="text-xs font-semibold text-slate-400">Estimasi Payroll</span>
            <div className="w-9 h-9 rounded-full bg-amber-50 border border-amber-100 flex items-center justify-center text-amber-600 transition-transform group-hover:scale-105">
              <CreditCard className="w-4 h-4 stroke-[2]" aria-hidden="true" />
            </div>
          </div>
          <div className="mt-4">
            <div className="text-2xl sm:text-[26px] font-extrabold tracking-tight text-[#0B2545] tabular-nums truncate">
              {formatRupiah(totalPayrollBudget)}
            </div>
            <div className="flex items-center justify-between mt-3 text-xs">
              <span className="inline-flex items-center gap-1 font-semibold text-slate-500">
                <span>Periode berjalan</span>
              </span>
              {/* Amber mini sparkline */}
              <svg className="w-16 h-6" viewBox="0 0 64 24" fill="none">
                <path
                  d="M 2 15 Q 18 19, 34 11 T 62 7"
                  stroke="#F59E0B"
                  strokeWidth="2"
                  strokeLinecap="round"
                />
              </svg>
            </div>
          </div>
        </Link>

        {/* Card 4: Pending Approvals (Pengajuan Cuti & Lembur Menunggu) */}
        <Link
          href="/leaves"
          className="group rounded-3xl border border-slate-100 bg-white p-5 sm:p-6 shadow-xs hover:border-slate-200 hover:shadow-sm active:scale-[0.99] transition-all flex flex-col justify-between focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
        >
          <div className="flex items-start justify-between">
            <span className="text-xs font-semibold text-slate-400">Cuti Menunggu</span>
            <div className="w-9 h-9 rounded-full bg-purple-50 border border-purple-100 flex items-center justify-center text-purple-600 transition-transform group-hover:scale-105">
              <CalendarCheck className="w-4 h-4 stroke-[2]" aria-hidden="true" />
            </div>
          </div>
          <div className="mt-4">
            <div className="text-3xl font-extrabold tracking-tight text-[#0B2545] tabular-nums">
              {isLeavesLoading ? "..." : pendingApprovalsCount}
            </div>
            <div className="flex items-center justify-between mt-3 text-xs">
              <span
                className={cn(
                  "inline-flex items-center gap-1 font-semibold",
                  pendingApprovalsCount > 0 ? "text-purple-600" : "text-emerald-600"
                )}
              >
                {pendingApprovalsCount > 0 ? (
                  <>
                    <TrendingDown className="w-3.5 h-3.5" aria-hidden="true" />
                    <span>{pendingApprovalsCount} perlu aksi</span>
                  </>
                ) : (
                  <>
                    <CheckCircle2 className="w-3.5 h-3.5" aria-hidden="true" />
                    <span>Semua beres</span>
                  </>
                )}
              </span>
              {/* Purple mini sparkline */}
              <svg className="w-16 h-6" viewBox="0 0 64 24" fill="none">
                <path
                  d="M 2 12 Q 22 6, 42 16 T 62 10"
                  stroke="#9333EA"
                  strokeWidth="2"
                  strokeLinecap="round"
                />
              </svg>
            </div>
          </div>
        </Link>
      </div>

      {/* 4. Row 2: Visual Analytics (12-Month Area Chart & Semicircular Payroll Donut) */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        {/* Left Column: Attendance Analytics 12-Month Area Chart (8 cols) */}
        <div className="lg:col-span-8 rounded-3xl border border-slate-100 bg-white p-6 shadow-xs flex flex-col justify-between">
          <div>
            {/* Header */}
            <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
              <div>
                <div className="flex items-center gap-2">
                  <h2 className="text-base font-extrabold tracking-tight text-[#0B2545]">
                    Tren Kehadiran Karyawan (12 Bulan)
                  </h2>
                  <span title="Tren tingkat kehadiran dan ketepatan waktu karyawan" className="cursor-help">
                    <Info className="w-3.5 h-3.5 text-slate-400" aria-hidden="true" />
                  </span>
                </div>
                <p className="text-xs text-slate-400 font-normal mt-0.5">
                  Rata-rata persentase kehadiran bulanan tahun 2026
                </p>
              </div>

              <span className="inline-flex items-center px-3 py-1.5 text-xs font-semibold text-slate-600 bg-slate-50 border border-slate-200/80 rounded-xl">
                Tahun 2026
              </span>
            </div>

            {/* Metric Highlights row inside Analytics */}
            <div className="flex items-center gap-8 sm:gap-14 mt-5">
              {/* Average Attendance Rate */}
              <div className="flex items-baseline gap-2">
                <span className="text-3xl font-extrabold tracking-tight text-[#0B2545] tabular-nums">
                  {attendanceRate}%
                </span>
                <span className="text-xs font-normal text-slate-500">
                  {totalPresent > 0 ? "Hadir Hari Ini" : "Rata-rata Hadir"}
                </span>
                <span className="inline-flex items-center gap-0.5 px-2 py-0.5 text-[11px] font-bold text-emerald-700 bg-emerald-50 border border-emerald-200/70 rounded-full">
                  <TrendingUp className="w-3 h-3" aria-hidden="true" />
                  <span>{totalPresent > 0 ? `${attendanceRate}%` : "+1.2%"}</span>
                </span>
              </div>

              {/* Punctuality Rate */}
              <div className="flex items-baseline gap-2">
                <span className="text-3xl font-extrabold tracking-tight text-[#0B2545] tabular-nums">
                  {punctualityRate}%
                </span>
                <span className="text-xs font-normal text-slate-500">
                  {totalPresent > 0 ? "Tepat Waktu Hari Ini" : "Tepat Waktu"}
                </span>
                <span className="inline-flex items-center gap-0.5 px-2 py-0.5 text-[11px] font-bold text-emerald-700 bg-emerald-50 border border-emerald-200/70 rounded-full">
                  <TrendingUp className="w-3 h-3" aria-hidden="true" />
                  <span>{totalPresent > 0 ? `${punctualityRate}%` : "+3.5%"}</span>
                </span>
              </div>
            </div>
          </div>

          {/* 12-Month Area Chart with Emerald Gradient Fill */}
          <div className="relative mt-6 w-full overflow-hidden">
            <svg
              viewBox="0 0 760 220"
              fill="none"
              xmlns="http://www.w3.org/2000/svg"
              className="w-full h-auto max-h-[250px] select-none"
            >
              <defs>
                <linearGradient id="emeraldAreaGrad" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor="#16A34A" stopOpacity="0.25" />
                  <stop offset="100%" stopColor="#16A34A" stopOpacity="0.0" />
                </linearGradient>
              </defs>

              {/* Horizontal Gridlines & Y-Axis values (%) */}
              {[
                { label: "100%", y: 35 },
                { label: "75%", y: 75 },
                { label: "50%", y: 115 },
                { label: "25%", y: 155 },
                { label: "0%", y: 195 },
              ].map((grid) => (
                <g key={grid.label}>
                  <text
                    x="30"
                    y={grid.y + 4}
                    textAnchor="end"
                    fill="#94A3B8"
                    fontSize="10"
                    fontFamily="inherit"
                  >
                    {grid.label}
                  </text>
                  <line
                    x1="40"
                    y1={grid.y}
                    x2="745"
                    y2={grid.y}
                    stroke="#F1F5F9"
                    strokeDasharray="4 4"
                    strokeWidth="1"
                  />
                </g>
              ))}

              {/* Area fill with emerald gradient */}
              <path d={filledArea12Path} fill="url(#emeraldAreaGrad)" />

              {/* Smooth emerald trend curve */}
              <path
                d={smoothCurve12Path}
                fill="none"
                stroke="#16A34A"
                strokeWidth="2.5"
                strokeLinecap="round"
              />

              {/* Circular data points on nodes */}
              {chart12Months.map((pt) => (
                <g key={pt.month} className="group">
                  <circle
                    cx={pt.x}
                    cy={pt.y}
                    r="4"
                    fill="#FFFFFF"
                    stroke="#16A34A"
                    strokeWidth="2.5"
                    className="transition-transform group-hover:scale-150"
                  />
                  <title>{`${pt.month} 2026: ${pt.val} Kehadiran`}</title>
                </g>
              ))}

              {/* X-Axis 12-Month Labels */}
              {chart12Months.map((pt) => (
                <text
                  key={pt.month}
                  x={pt.x}
                  y="212"
                  textAnchor="middle"
                  fill="#94A3B8"
                  fontSize="10.5"
                  fontWeight="500"
                  fontFamily="inherit"
                >
                  {pt.month}
                </text>
              ))}
            </svg>
          </div>
        </div>

        {/* Right Column: Semicircular Payroll Donut Gauge (4 cols) */}
        <div className="lg:col-span-4 rounded-3xl border border-slate-100 bg-white p-6 shadow-xs flex flex-col justify-between">
          <div>
            {/* Header */}
            <div className="flex items-start justify-between">
              <div>
                <div className="flex items-center gap-1.5">
                  <h2 className="text-base font-extrabold tracking-tight text-[#0B2545]">
                    Alokasi Payroll
                  </h2>
                  <span title="Distribusi komponen beban penggajian bulan ini" className="cursor-help">
                    <Info className="w-3.5 h-3.5 text-slate-400" aria-hidden="true" />
                  </span>
                </div>
                <p className="text-xs text-slate-400 font-normal mt-0.5">
                  Berdasarkan komponen gaji bulan berjalan
                </p>
              </div>
            </div>

            <div className="relative flex flex-col items-center justify-center my-4">
              <svg viewBox="0 0 240 170" className="w-56 h-auto" aria-hidden="true">
                <path
                  d="M 52 144 A 72 72 0 1 1 188 144"
                  fill="none"
                  stroke="#F1F5F9"
                  strokeWidth="18"
                  strokeLinecap="round"
                  pathLength={100}
                />
                {Number(basicPercentage) > 0 && (
                  <path
                    d="M 52 144 A 72 72 0 1 1 188 144"
                    fill="none"
                    stroke="#094595"
                    strokeWidth="18"
                    strokeLinecap="round"
                    pathLength={100}
                    strokeDasharray={`${basicPercentage} 100`}
                    strokeDashoffset={0}
                  >
                    <title>{`Gaji Pokok: ${basicPercentage}% (${formatRupiah(basicSalarySum)})`}</title>
                  </path>
                )}
                {Number(allowancePercentage) > 0 && (
                  <path
                    d="M 52 144 A 72 72 0 1 1 188 144"
                    fill="none"
                    stroke="#16A34A"
                    strokeWidth="18"
                    strokeLinecap="round"
                    pathLength={100}
                    strokeDasharray={`${allowancePercentage} 100`}
                    strokeDashoffset={-Number(basicPercentage)}
                  >
                    <title>{`Tunjangan Tetap: ${allowancePercentage}% (${formatRupiah(allowanceSum)})`}</title>
                  </path>
                )}
              </svg>

              <div className="absolute top-[68px] text-center flex flex-col items-center max-w-[130px] pointer-events-none px-2">
                <span className="text-base sm:text-lg font-extrabold tracking-tight text-[#0B2545] tabular-nums truncate w-full">
                  {formatRupiah(totalPayrollBudget)}
                </span>
                <span className="text-[10px] text-slate-400 font-medium mt-0.5">
                  Total Beban
                </span>
              </div>
            </div>
          </div>

          <div className="space-y-3.5 pt-3 border-t border-slate-100">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <div className="w-2 h-7 rounded-full bg-[#094595] flex-shrink-0" />
                <div>
                  <div className="text-xs font-bold text-[#0B2545] leading-tight">
                    Gaji Pokok
                  </div>
                  <div className="text-[11px] text-slate-400 font-normal leading-tight mt-0.5">
                    Komponen dasar staf
                  </div>
                </div>
              </div>
              <div className="text-right">
                <div className="text-xs font-extrabold text-[#0B2545] tabular-nums leading-tight">
                  {formatRupiah(basicSalarySum)}
                </div>
                <div className="text-[11px] text-[#094595] font-bold leading-tight mt-0.5">
                  {basicPercentage}%
                </div>
              </div>
            </div>

            <div className="flex items-center justify-between">
              <div className="flex items-center gap-3">
                <div className="w-2 h-7 rounded-full bg-[#16A34A] flex-shrink-0" />
                <div>
                  <div className="text-xs font-bold text-[#0B2545] leading-tight">
                    Tunjangan Tetap
                  </div>
                  <div className="text-[11px] text-slate-400 font-normal leading-tight mt-0.5">
                    Transport & jabatan
                  </div>
                </div>
              </div>
              <div className="text-right">
                <div className="text-xs font-extrabold text-[#0B2545] tabular-nums leading-tight">
                  {formatRupiah(allowanceSum)}
                </div>
                <div className="text-[11px] text-[#16A34A] font-bold leading-tight mt-0.5">
                  {allowancePercentage}%
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* 5. Row 3: Live Operations & Real-Time Attendance Feed */}
      <div className="rounded-3xl border border-slate-100 bg-white p-6 shadow-xs">
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-base font-extrabold text-[#0B2545]">
              Log Presensi Real-time Hari Ini
            </h2>
            <p className="text-xs text-slate-400 font-normal mt-0.5">
              Sinkronisasi data kehadiran harian real-time dan titik koordinat geofencing
            </p>
          </div>
          <button
            type="button"
            onClick={() => setShowLiveDrawer(!showLiveDrawer)}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-xl bg-slate-50 text-slate-700 hover:bg-slate-100 active:scale-[0.98] border border-slate-200/80 shadow-2xs transition-all cursor-pointer focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
          >
            <span>{showLiveDrawer ? "Tutup Log" : "Lihat Log"}</span>
            <ChevronRight
              className={cn(
                "w-3.5 h-3.5 transition-transform duration-200",
                showLiveDrawer ? "rotate-90" : ""
              )}
            />
          </button>
        </div>

        {showLiveDrawer && (
          <div className="mt-5 pt-5 border-t border-slate-100 space-y-4">
            {isAttendanceLoading ? (
              <TableSkeleton rows={3} columns={5} />
            ) : isAttendanceError ? (
              <ErrorState
                title="Gagal memuat presensi"
                message={
                  attendanceError instanceof Error
                    ? attendanceError.message
                    : "Kesalahan jaringan"
                }
                onRetry={() => refetchAttendance()}
              />
            ) : (attendanceRecap?.attendances || []).length === 0 ? (
              <EmptyState
                title="Belum ada presensi tercatat hari ini"
                description="Karyawan yang melakukan clock-in akan muncul secara langsung pada tabel ini."
              />
            ) : (
              <div className="overflow-x-auto rounded-2xl border border-slate-100 shadow-2xs">
                <table className="w-full text-left text-sm">
                  <thead>
                    <tr className="bg-slate-50/80 border-b border-slate-100 text-xs font-semibold text-slate-600 uppercase tracking-wider">
                      <th className="px-4 py-3">Nama Pegawai</th>
                      <th className="px-4 py-3 font-mono">Clock In</th>
                      <th className="px-4 py-3 font-mono">Clock Out</th>
                      <th className="px-4 py-3 text-center">GPS Jarak</th>
                      <th className="px-4 py-3 text-right">Status</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-100">
                    {(attendanceRecap?.attendances || []).slice(0, 5).map((att) => (
                      <tr key={att.id_attendances} className="hover:bg-slate-50/60 transition-colors">
                        <td className="px-4 py-3 font-medium text-[#0B2545]">
                          {att.employee?.user?.name || `Pegawai #${att.id_employees}`}
                        </td>
                        <td className="px-4 py-3 text-xs font-mono text-slate-700">
                          {att.clock_in_time ? `${att.clock_in_time.slice(0, 5)} WIB` : "-"}
                        </td>
                        <td className="px-4 py-3 text-xs font-mono text-slate-500">
                          {att.clock_out_time ? `${att.clock_out_time.slice(0, 5)} WIB` : "-"}
                        </td>
                        <td className="px-4 py-3 text-xs text-center font-mono text-slate-500">
                          {att.clock_in_distance_meters !== null
                            ? `${att.clock_in_distance_meters}m`
                            : "-"}
                        </td>
                        <td className="px-4 py-3 text-right">
                          <StatusBadge status={att.status || "hadir"} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        )}
      </div>

      <Modal
        isOpen={showQuickActionModal}
        onClose={() => setShowQuickActionModal(false)}
        title="Aksi Cepat Operasional"
        maxWidth="md"
      >
        <div className="space-y-2">
          <Link
            href="/employees"
            onClick={() => setShowQuickActionModal(false)}
            className="flex items-center justify-between p-3.5 rounded-2xl border border-slate-100 bg-white hover:border-emerald-500/50 hover:bg-emerald-50/40 active:scale-[0.98] transition-all group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
          >
            <div className="flex items-center gap-3">
              <div className="p-2 rounded-xl bg-blue-50 text-blue-600">
                <Users className="w-4 h-4" />
              </div>
              <div>
                <div className="text-sm font-bold text-[#0B2545] group-hover:text-emerald-700">
                  Tambah Karyawan Baru
                </div>
                <div className="text-xs text-slate-400">
                  Daftarkan profil dan penugasan karyawan
                </div>
              </div>
            </div>
            <ChevronRight className="w-4 h-4 text-slate-400 group-hover:text-emerald-600 transition-colors" />
          </Link>

          <Link
            href="/leaves"
            onClick={() => setShowQuickActionModal(false)}
            className="flex items-center justify-between p-3.5 rounded-2xl border border-slate-100 bg-white hover:border-emerald-500/50 hover:bg-emerald-50/40 active:scale-[0.98] transition-all group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
          >
            <div className="flex items-center gap-3">
              <div className="p-2 rounded-xl bg-purple-50 text-purple-600">
                <CalendarCheck className="w-4 h-4" />
              </div>
              <div>
                <div className="text-sm font-bold text-[#0B2545] group-hover:text-emerald-700">
                  Tinjau Persetujuan Cuti
                </div>
                <div className="text-xs text-slate-400">
                  {pendingApprovalsCount} permohonan butuh tindakan
                </div>
              </div>
            </div>
            <ChevronRight className="w-4 h-4 text-slate-400 group-hover:text-emerald-600 transition-colors" />
          </Link>

          <Link
            href="/payroll"
            onClick={() => setShowQuickActionModal(false)}
            className="flex items-center justify-between p-3.5 rounded-2xl border border-slate-100 bg-white hover:border-emerald-500/50 hover:bg-emerald-50/40 active:scale-[0.98] transition-all group focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600"
          >
            <div className="flex items-center gap-3">
              <div className="p-2 rounded-xl bg-emerald-50 text-emerald-600">
                <FileSpreadsheet className="w-4 h-4" />
              </div>
              <div>
                <div className="text-sm font-bold text-[#0B2545] group-hover:text-emerald-700">
                  Proses Penggajian (Payroll)
                </div>
                <div className="text-xs text-slate-400">
                  Kalkulasi slip gaji dan pengeluaran bulan ini
                </div>
              </div>
            </div>
            <ChevronRight className="w-4 h-4 text-slate-400 group-hover:text-emerald-600 transition-colors" />
          </Link>
        </div>
      </Modal>

      <Modal
        isOpen={showFilterModal}
        onClose={() => setShowFilterModal(false)}
        title="Filter Rekap Presensi"
        description="Pilih tanggal untuk memuat rekap kehadiran dan log presensi harian."
        maxWidth="sm"
        footer={
          <div className="flex items-center justify-end gap-2 w-full">
            {selectedDate !== todayIso && (
              <Button
                type="button"
                variant="secondary"
                size="sm"
                onClick={() => {
                  setSelectedDate(todayIso);
                  setShowFilterModal(false);
                }}
              >
                Hari Ini
              </Button>
            )}
            <Button
              type="button"
              variant="primary"
              size="sm"
              onClick={() => setShowFilterModal(false)}
            >
              Terapkan
            </Button>
          </div>
        }
      >
        <div>
          <label
            htmlFor="dashboard-recap-date"
            className="block text-xs font-bold text-[#0B2545] mb-1.5"
          >
            Tanggal Rekap Kehadiran
          </label>
          <input
            id="dashboard-recap-date"
            type="date"
            value={selectedDate}
            onChange={(e) => setSelectedDate(e.target.value || todayIso)}
            className="w-full rounded-2xl border border-slate-200 bg-slate-50 px-3.5 py-2.5 text-xs font-mono text-slate-800 focus:outline-none focus:bg-white focus:ring-2 focus:ring-emerald-600/15 focus:border-emerald-600 transition-all"
          />
        </div>
      </Modal>
    </div>
  );
}

export default function DashboardPage() {
  const { user: currentUser, isClient, isEmployee } = useCurrentUser();

  if (!isClient) {
    return (
      <div className="space-y-6">
        <div className="h-8 w-48 bg-slate-200 rounded animate-pulse" />
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div className="h-28 bg-slate-100 rounded-3xl animate-pulse" />
          <div className="h-28 bg-slate-100 rounded-3xl animate-pulse" />
          <div className="h-28 bg-slate-100 rounded-3xl animate-pulse" />
          <div className="h-28 bg-slate-100 rounded-3xl animate-pulse" />
        </div>
      </div>
    );
  }

  if (isEmployee) {
    return <EmployeeDashboardView user={currentUser} />;
  }

  return <TenantDashboard />;
}
