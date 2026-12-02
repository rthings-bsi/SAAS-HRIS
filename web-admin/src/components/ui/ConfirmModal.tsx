"use client";

import type { ReactNode } from "react";
import { AlertTriangle } from "lucide-react";
import { Modal } from "@/components/ui/Modal";
import { Button } from "@/components/ui/Button";
import { cn } from "@/lib/utils";

interface ConfirmModalProps {
  isOpen: boolean;
  onClose: () => void;
  onConfirm: () => void;
  title: string;
  description?: string;
  confirmLabel: string;
  cancelLabel?: string;
  confirmVariant?: "danger" | "primary";
  confirmDisabled?: boolean;
  isLoading?: boolean;
  error?: string | null;
  icon?: ReactNode;
  iconTone?: "rose" | "amber" | "emerald";
  maxWidth?: "sm" | "md";
  children: ReactNode;
}

const iconToneClasses = {
  rose: "bg-rose-50 text-rose-600",
  amber: "bg-amber-50 text-amber-600",
  emerald: "bg-emerald-50 text-emerald-600",
};

export function ConfirmModal({
  isOpen,
  onClose,
  onConfirm,
  title,
  description,
  confirmLabel,
  cancelLabel = "Batal",
  confirmVariant = "danger",
  confirmDisabled = false,
  isLoading = false,
  error,
  icon,
  iconTone = "rose",
  maxWidth = "md",
  children,
}: ConfirmModalProps) {
  const handleClose = () => {
    if (!isLoading) onClose();
  };

  return (
    <Modal
      isOpen={isOpen}
      onClose={handleClose}
      title={title}
      description={description}
      maxWidth={maxWidth}
      footer={
        <div className="flex items-center justify-end gap-2 w-full">
          <Button
            type="button"
            variant="secondary"
            size="sm"
            disabled={isLoading}
            onClick={handleClose}
          >
            {cancelLabel}
          </Button>
          <Button
            type="button"
            variant={confirmVariant}
            size="sm"
            isLoading={isLoading}
            disabled={confirmDisabled}
            onClick={onConfirm}
          >
            {confirmLabel}
          </Button>
        </div>
      }
    >
      {error && (
        <div
          role="alert"
          className="mb-3 rounded-xl border border-rose-200 bg-rose-50 p-3 text-xs text-rose-700 font-medium"
        >
          {error}
        </div>
      )}
      <div className="flex items-start gap-3 py-2">
        <div className={cn("p-2.5 rounded-xl flex-shrink-0", iconToneClasses[iconTone])}>
          {icon ?? <AlertTriangle className="w-5 h-5" aria-hidden="true" />}
        </div>
        <div className="min-w-0 flex-1">{children}</div>
      </div>
    </Modal>
  );
}
