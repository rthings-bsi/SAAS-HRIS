"use client";

import { Plus } from "lucide-react";

interface MobileFabProps {
  onClick: () => void;
  ariaLabel: string;
}

export function MobileFab({ onClick, ariaLabel }: MobileFabProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-label={ariaLabel}
      className="sm:hidden fixed bottom-20 right-4 z-40 w-14 h-14 rounded-full bg-[#16A34A] hover:bg-[#15803D] active:scale-90 text-white shadow-[0_8px_24px_rgba(22,163,74,0.35)] flex items-center justify-center transition-transform cursor-pointer focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-emerald-500/30"
    >
      <Plus className="w-7 h-7 stroke-[2.5]" aria-hidden="true" />
    </button>
  );
}
