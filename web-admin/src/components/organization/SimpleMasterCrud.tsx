"use client";

import React, { useState } from "react";
import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
import { Plus, Trash2, Edit2, AlertCircle } from "lucide-react";
import { Button } from "@/components/ui/Button";
import { Card, CardHeader, CardTitle } from "@/components/ui/Card";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ui/ConfirmModal";
import { MobileFab } from "@/components/ui/MobileFab";
import { TableSkeleton } from "@/components/ui/LoadingSkeleton";
import { EmptyState } from "@/components/ui/EmptyState";
import { ErrorState } from "@/components/ui/ErrorState";
import { RoleGuard } from "@/components/auth/RoleGuard";
import { apiClient, ApiError } from "@/lib/axios";
import { unwrapList } from "@/lib/utils";
import type { ApiResponse } from "@/types";

export interface SimpleMasterCrudConfig<T extends { name: string }> {
  queryKey: string;
  endpoint: string;
  getId: (item: T) => number;
  codePrefix: string;
  icon: React.ComponentType<{ className?: string }>;
  guardFallbackTitle: string;
  guardFallbackMessage: string;
  pageTitle: string;
  pageSubtitle: string;
  addButtonLabel: string;
  fabAriaLabel: string;
  cardTitle: string;
  cardSubtitle: string;
  errorTitle: string;
  emptyTitle: string;
  emptyDescription: string;
  nameColumnLabel: string;
  codeColumnLabel: string;
  entityLabel: string;
  formId: string;
  inputId: string;
  inputPlaceholder: string;
  createModalTitle: string;
  editModalTitle: string;
  createModalDescription: string;
  editModalDescription: string;
  createSubmitLabel: string;
  requiredFieldError: string;
  requiredFormError: string;
  deleteModalTitle: string;
  deleteConfirmLabel: string;
  deleteSubjectPrefix: string;
  deleteWarning: string;
  deleteErrorFallback: string;
}

export function SimpleMasterCrud<T extends { name: string }>(
  props: SimpleMasterCrudConfig<T>
) {
  return (
    <RoleGuard
      allowedRoles={["superadmin", "super_admin", "owner", "hr", "manager"]}
      fallbackTitle={props.guardFallbackTitle}
      fallbackMessage={props.guardFallbackMessage}
    >
      <SimpleMasterCrudContent {...props} />
    </RoleGuard>
  );
}

function SimpleMasterCrudContent<T extends { name: string }>({
  queryKey,
  endpoint,
  getId,
  codePrefix,
  icon: Icon,
  pageTitle,
  pageSubtitle,
  addButtonLabel,
  fabAriaLabel,
  cardTitle,
  cardSubtitle,
  errorTitle,
  emptyTitle,
  emptyDescription,
  nameColumnLabel,
  codeColumnLabel,
  entityLabel,
  formId,
  inputId,
  inputPlaceholder,
  createModalTitle,
  editModalTitle,
  createModalDescription,
  editModalDescription,
  createSubmitLabel,
  requiredFieldError,
  requiredFormError,
  deleteModalTitle,
  deleteConfirmLabel,
  deleteSubjectPrefix,
  deleteWarning,
  deleteErrorFallback,
}: SimpleMasterCrudConfig<T>) {
  const queryClient = useQueryClient();

  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingItem, setEditingItem] = useState<T | null>(null);
  const [deletingItem, setDeletingItem] = useState<T | null>(null);
  const [deleteError, setDeleteError] = useState<string | null>(null);
  const [formError, setFormError] = useState<string | null>(null);
  const [fieldErrors, setFieldErrors] = useState<Record<string, string[]>>({});
  const [name, setName] = useState("");

  const {
    data: items = [],
    isLoading,
    isError,
    error,
    refetch,
  } = useQuery({
    queryKey: [queryKey],
    queryFn: async () => {
      const response = await apiClient.get<ApiResponse<T[]>>(endpoint);
      return response.data.success ? unwrapList<T>(response.data.data) : [];
    },
  });

  const handleSaveError = (err: unknown) => {
    if (err instanceof ApiError) {
      setFormError(err.message || "Validasi gagal.");
      if (err.errors) setFieldErrors(err.errors);
    } else if (err instanceof Error) {
      setFormError(err.message || "Terjadi kendala pada server.");
    } else {
      setFormError("Terjadi kendala saat menyimpan data.");
    }
  };

  const handleSaveSuccess = (data: ApiResponse<T>, fallbackMsg: string) => {
    if (data.success) {
      setIsModalOpen(false);
      setEditingItem(null);
      setName("");
      setFieldErrors({});
      setFormError(null);
      queryClient.invalidateQueries({ queryKey: [queryKey] });
    } else {
      setFormError(data.message || fallbackMsg);
    }
  };

  const createMutation = useMutation({
    mutationFn: async (payload: { name: string }) => {
      const response = await apiClient.post<ApiResponse<T>>(endpoint, payload);
      return response.data;
    },
    onSuccess: (data) => handleSaveSuccess(data, `Gagal menyimpan ${entityLabel} baru.`),
    onError: handleSaveError,
  });

  const updateMutation = useMutation({
    mutationFn: async ({ id, payload }: { id: number; payload: { name: string } }) => {
      const response = await apiClient.put<ApiResponse<T>>(`${endpoint}/${id}`, payload);
      return response.data;
    },
    onSuccess: (data) => handleSaveSuccess(data, `Gagal memperbarui ${entityLabel}.`),
    onError: handleSaveError,
  });

  const deleteMutation = useMutation({
    mutationFn: async (id: number) => {
      await apiClient.delete(`${endpoint}/${id}`);
    },
    onSuccess: () => {
      setDeletingItem(null);
      setDeleteError(null);
      queryClient.invalidateQueries({ queryKey: [queryKey] });
    },
    onError: (err: Error) => {
      setDeleteError(err.message || deleteErrorFallback);
    },
  });

  const handleOpenCreateModal = () => {
    setEditingItem(null);
    setName("");
    setFormError(null);
    setFieldErrors({});
    setIsModalOpen(true);
  };

  const handleOpenEditModal = (item: T) => {
    setEditingItem(item);
    setName(item.name);
    setFormError(null);
    setFieldErrors({});
    setIsModalOpen(true);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);
    setFieldErrors({});

    const trimmedName = name.trim();
    if (!trimmedName) {
      setFieldErrors({ name: [requiredFieldError] });
      setFormError(requiredFormError);
      return;
    }

    if (editingItem) {
      updateMutation.mutate({ id: getId(editingItem), payload: { name: trimmedName } });
    } else {
      createMutation.mutate({ name: trimmedName });
    }
  };

  const isPending = createMutation.isPending || updateMutation.isPending;

  return (
    <div className="space-y-6 max-w-7xl mx-auto">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight text-[#0B2545]">{pageTitle}</h1>
          <p className="text-sm text-slate-500 mt-0.5 font-normal">{pageSubtitle}</p>
        </div>

        <div className="hidden sm:flex items-center gap-2">
          <Button
            variant="primary"
            size="sm"
            onClick={handleOpenCreateModal}
            leftIcon={<Plus className="w-4 h-4" aria-hidden="true" />}
          >
            {addButtonLabel}
          </Button>
        </div>
      </div>

      <Card>
        <CardHeader className="p-5 border-b border-slate-100/80">
          <CardTitle>{cardTitle}</CardTitle>
          <p className="text-xs text-slate-500 mt-1 font-normal">{cardSubtitle}</p>
        </CardHeader>

        {isLoading ? (
          <TableSkeleton rows={4} columns={3} />
        ) : isError ? (
          <div className="p-6">
            <ErrorState
              title={errorTitle}
              message={error instanceof Error ? error.message : "Terjadi kendala pada server."}
              onRetry={() => refetch()}
            />
          </div>
        ) : items.length === 0 ? (
          <div className="p-6">
            <EmptyState
              title={emptyTitle}
              description={emptyDescription}
              actionLabel={addButtonLabel}
              onAction={handleOpenCreateModal}
            />
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead>
                <tr className="bg-slate-50/80 backdrop-blur-xs border-b border-slate-200/70 text-xs font-semibold text-slate-500 uppercase tracking-wider">
                  <th scope="col" className="px-5 py-3">{nameColumnLabel}</th>
                  <th scope="col" className="px-5 py-3">{codeColumnLabel}</th>
                  <th scope="col" className="px-5 py-3 text-right">Aksi</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {items.map((item) => {
                  const id = getId(item);
                  return (
                    <tr key={id} className="hover:bg-slate-50/60 transition-colors">
                      <td className="px-5 py-3.5">
                        <div className="flex items-center gap-2.5 font-medium text-slate-900">
                          <div className="w-8 h-8 rounded-xl bg-[#DCFCE7] border border-[#BBF7D0] text-[#15803D] flex items-center justify-center flex-shrink-0 shadow-2xs">
                            <Icon className="w-4 h-4" />
                          </div>
                          <span className="font-semibold text-slate-900">{item.name}</span>
                        </div>
                      </td>
                      <td className="px-5 py-3.5 text-xs font-mono tabular-nums text-slate-500">
                        {codePrefix}-{String(id).padStart(3, "0")}
                      </td>
                      <td className="px-5 py-3.5 text-right">
                        <div className="flex items-center justify-end gap-1.5">
                          <button
                            type="button"
                            onClick={() => handleOpenEditModal(item)}
                            aria-label={`Ubah ${entityLabel} ${item.name}`}
                            className="p-1.5 rounded-xl text-slate-500 hover:text-slate-800 hover:bg-slate-100 active:scale-95 transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600 cursor-pointer"
                          >
                            <Edit2 className="w-4 h-4" aria-hidden="true" />
                          </button>
                          <button
                            type="button"
                            onClick={() => setDeletingItem(item)}
                            aria-label={`Hapus ${entityLabel} ${item.name}`}
                            className="p-1.5 rounded-xl text-rose-500 hover:text-rose-700 hover:bg-rose-50 active:scale-95 transition-all focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-rose-500 cursor-pointer"
                          >
                            <Trash2 className="w-4 h-4" aria-hidden="true" />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </Card>

      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingItem ? editModalTitle : createModalTitle}
        description={editingItem ? editModalDescription : createModalDescription}
        maxWidth="md"
        footer={
          <div className="flex items-center justify-end gap-2.5 w-full">
            <Button
              type="button"
              variant="secondary"
              size="sm"
              onClick={() => setIsModalOpen(false)}
            >
              Batal
            </Button>
            <Button
              form={formId}
              type="submit"
              variant="primary"
              size="sm"
              isLoading={isPending}
            >
              {editingItem ? "Simpan Perubahan" : createSubmitLabel}
            </Button>
          </div>
        }
      >
        <form id={formId} onSubmit={handleSubmit} noValidate className="space-y-4 text-sm">
          {formError && (
            <div
              role="alert"
              className="rounded-xl border border-rose-200 bg-rose-50 p-3.5 text-xs text-rose-700"
            >
              <div className="flex items-start gap-2">
                <AlertCircle className="w-4 h-4 text-rose-600 flex-shrink-0 mt-0.5" aria-hidden="true" />
                <p className="font-semibold">{formError}</p>
              </div>
            </div>
          )}

          <div>
            <label htmlFor={inputId} className="block text-xs font-semibold text-slate-700 mb-1.5">
              {nameColumnLabel} <span className="text-rose-500">*</span>
            </label>
            <input
              id={inputId}
              type="text"
              required
              value={name}
              onChange={(e) => {
                setName(e.target.value);
                if (fieldErrors.name) setFieldErrors({});
              }}
              placeholder={inputPlaceholder}
              aria-invalid={fieldErrors.name ? "true" : undefined}
              aria-describedby={fieldErrors.name ? `${inputId}-error` : undefined}
              className={`w-full px-3.5 py-2 text-sm rounded-xl border shadow-2xs transition-all outline-none ${
                fieldErrors.name
                  ? "border-rose-400 bg-rose-50/30 focus:border-rose-500 focus:ring-2 focus:ring-rose-500/20"
                  : "border-slate-200/80 bg-white/95 placeholder:text-slate-400 focus:border-emerald-600 focus:ring-2 focus:ring-emerald-600/20"
              }`}
            />
            {fieldErrors.name && (
              <p id={`${inputId}-error`} className="mt-1 text-xs text-rose-600 font-medium">
                {fieldErrors.name[0]}
              </p>
            )}
          </div>
        </form>
      </Modal>

      <ConfirmModal
        isOpen={!!deletingItem}
        onClose={() => {
          setDeletingItem(null);
          setDeleteError(null);
        }}
        onConfirm={() => deletingItem && deleteMutation.mutate(getId(deletingItem))}
        title={deleteModalTitle}
        confirmLabel={deleteConfirmLabel}
        isLoading={deleteMutation.isPending}
        error={deleteError}
      >
        <p className="text-sm text-slate-700">
          Apakah Anda yakin ingin menghapus {deleteSubjectPrefix}{" "}
          <strong className="text-slate-900">{deletingItem?.name}</strong>?
        </p>
        <p className="text-xs text-slate-500 mt-1">{deleteWarning}</p>
      </ConfirmModal>

      <MobileFab onClick={handleOpenCreateModal} ariaLabel={fabAriaLabel} />
    </div>
  );
}
