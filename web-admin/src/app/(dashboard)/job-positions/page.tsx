"use client";

import { Briefcase } from "lucide-react";
import { SimpleMasterCrud } from "@/components/organization/SimpleMasterCrud";
import type { JobPosition } from "@/types";

export default function JobPositionsPage() {
  return (
    <SimpleMasterCrud<JobPosition>
      queryKey="job-positions"
      endpoint="/job-positions"
      getId={(p) => p.id_job_positions}
      codePrefix="POS"
      icon={Briefcase}
      guardFallbackTitle="Akses Jabatan & Posisi Dibatasi"
      guardFallbackMessage="Master jabatan dan jenjang karir hanya dapat dikelola oleh Administrator, HRD, dan Manager."
      pageTitle="Jabatan & Posisi Karyawan"
      pageSubtitle="Kelola tingkatan peran, profesi, dan jabatan kerja dalam struktur perusahaan."
      addButtonLabel="Tambah Jabatan"
      fabAriaLabel="Tambah Jabatan Baru"
      cardTitle="Daftar Posisi Jabatan"
      cardSubtitle="Jabatan menentukan hierarki peran staf dan acuan kompensasi penggajian."
      errorTitle="Gagal Memuat Jabatan"
      emptyTitle="Belum ada data jabatan posisi"
      emptyDescription="Daftarkan jabatan pertama staf Anda (contoh: Staff Gudang, Kasir, Manager Operasional, Software Engineer)."
      nameColumnLabel="Nama Jabatan Posisi"
      codeColumnLabel="Kode Jabatan"
      entityLabel="jabatan"
      formId="job-position-form"
      inputId="pos-name"
      inputPlaceholder="Contoh: Barista, Staff Gudang, HR Officer"
      createModalTitle="Tambah Jabatan Baru"
      editModalTitle="Ubah Jabatan Posisi"
      createModalDescription="Lengkapi nama posisi atau peran staf baru."
      editModalDescription="Perbarui nama jabatan yang dipilih."
      createSubmitLabel="Simpan Jabatan"
      requiredFieldError="Nama posisi jabatan wajib diisi."
      requiredFormError="Silakan isi nama jabatan posisi."
      deleteModalTitle="Konfirmasi Hapus Jabatan Posisi"
      deleteConfirmLabel="Hapus Jabatan"
      deleteSubjectPrefix="jabatan posisi"
      deleteWarning="Tindakan ini tidak dapat dibatalkan. Karyawan dengan posisi ini perlu diperbarui peran jabatannya."
      deleteErrorFallback="Gagal menghapus jabatan posisi."
    />
  );
}
