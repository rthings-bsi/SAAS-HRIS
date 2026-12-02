"use client";

import { Building2 } from "lucide-react";
import { SimpleMasterCrud } from "@/components/organization/SimpleMasterCrud";
import type { Department } from "@/types";

export default function DepartmentsPage() {
  return (
    <SimpleMasterCrud<Department>
      queryKey="departments"
      endpoint="/departments"
      getId={(d) => d.id_departments}
      codePrefix="DEP"
      icon={Building2}
      guardFallbackTitle="Akses Departemen Dibatasi"
      guardFallbackMessage="Pengaturan struktur departemen dan divisi hanya dapat dikelola oleh Administrator, HRD, dan Manager."
      pageTitle="Departemen Perusahaan"
      pageSubtitle="Kelola unit departemen atau divisi kerja dalam struktur organisasi."
      addButtonLabel="Tambah Departemen"
      fabAriaLabel="Tambah Departemen Baru"
      cardTitle="Daftar Departemen"
      cardSubtitle="Departemen digunakan untuk pengelompokan penempatan karyawan dan pelaporan HR."
      errorTitle="Gagal Memuat Departemen"
      emptyTitle="Belum ada data departemen"
      emptyDescription="Daftarkan departemen pertama organisasi Anda (contoh: Operasional, IT, HRD, Keuangan)."
      nameColumnLabel="Nama Departemen"
      codeColumnLabel="ID Departemen"
      entityLabel="departemen"
      formId="department-form"
      inputId="dept-name"
      inputPlaceholder="Contoh: Operasional & Logistik"
      createModalTitle="Tambah Departemen Baru"
      editModalTitle="Ubah Departemen"
      createModalDescription="Lengkapi nama divisi atau unit kerja baru."
      editModalDescription="Perbarui nama departemen yang dipilih."
      createSubmitLabel="Simpan Departemen"
      requiredFieldError="Nama departemen wajib diisi."
      requiredFormError="Silakan isi nama departemen."
      deleteModalTitle="Konfirmasi Hapus Departemen"
      deleteConfirmLabel="Hapus Departemen"
      deleteSubjectPrefix="departemen"
      deleteWarning="Tindakan ini tidak dapat dibatalkan. Karyawan yang tergabung dalam departemen ini perlu diperbarui divisinya."
      deleteErrorFallback="Gagal menghapus departemen."
    />
  );
}
