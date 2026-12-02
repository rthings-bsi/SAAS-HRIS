"use client";

import { useState, useRef, useCallback, useEffect } from "react";
import { CheckCircle2, AlertCircle } from "lucide-react";
import { cn } from "@/lib/utils";

export interface ToastMessage {
  type: "success" | "error";
  message: string;
}

export function useToast(defaultDurationMs = 4000) {
  const [toast, setToast] = useState<ToastMessage | null>(null);
  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null);

  const dismiss = useCallback(() => {
    if (timerRef.current) {
      clearTimeout(timerRef.current);
      timerRef.current = null;
    }
    setToast(null);
  }, []);

  const showToast = useCallback(
    (type: ToastMessage["type"], message: string, durationMs = defaultDurationMs) => {
      if (timerRef.current) clearTimeout(timerRef.current);
      setToast({ type, message });
      if (durationMs > 0) {
        timerRef.current = setTimeout(() => {
          setToast(null);
          timerRef.current = null;
        }, durationMs);
      }
    },
    [defaultDurationMs]
  );

  useEffect(() => {
    return () => {
      if (timerRef.current) clearTimeout(timerRef.current);
    };
  }, []);

  return { toast, showToast, dismiss };
}

interface ToastBannerProps {
  toast: ToastMessage | null;
  onDismiss: () => void;
}

export function ToastBanner({ toast, onDismiss }: ToastBannerProps) {
  if (!toast) return null;
  const isSuccess = toast.type === "success";

  return (
    <div
      role={isSuccess ? "status" : "alert"}
      className={cn(
        "flex items-center justify-between p-3.5 sm:p-4 rounded-2xl text-xs sm:text-sm font-medium border shadow-[0_2px_8px_rgba(0,0,0,0.04)] transition-all",
        isSuccess
          ? "bg-emerald-50/90 border-emerald-200 text-emerald-800"
          : "bg-rose-50/90 border-rose-200 text-rose-800"
      )}
    >
      <div className="flex items-center gap-2.5 min-w-0">
        {isSuccess ? (
          <CheckCircle2 className="w-5 h-5 text-emerald-600 flex-shrink-0" aria-hidden="true" />
        ) : (
          <AlertCircle className="w-5 h-5 text-rose-600 flex-shrink-0" aria-hidden="true" />
        )}
        <span>{toast.message}</span>
      </div>
      <button
        type="button"
        onClick={onDismiss}
        className="text-xs font-semibold hover:underline cursor-pointer ml-3 flex-shrink-0 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-emerald-600 rounded"
      >
        Tutup
      </button>
    </div>
  );
}
