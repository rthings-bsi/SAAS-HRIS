import { cn } from "@/lib/utils";

interface SkeletonProps {
  className?: string;
}

export function Skeleton({ className }: SkeletonProps) {
  return (
    <div
      aria-hidden="true"
      className={cn("animate-pulse bg-slate-200/80 rounded-lg", className)}
    />
  );
}

interface TableSkeletonProps {
  rows?: number;
  columns?: number;
  className?: string;
}

export function TableSkeleton({
  rows = 5,
  columns = 4,
  className,
}: TableSkeletonProps) {
  return (
    <div
      role="status"
      aria-label="Memuat tabel data"
      className={cn(
        "w-full rounded-2xl border border-slate-200/80 bg-white/95 backdrop-blur-md overflow-hidden shadow-[0_1px_3px_rgba(0,0,0,0.03),0_1px_2px_rgba(0,0,0,0.02)]",
        className
      )}
    >
      <div className="flex items-center gap-4 px-5 py-3.5 bg-slate-50/80 backdrop-blur-xs border-b border-slate-200/70">
        {Array.from({ length: columns }).map((_, i) => (
          <Skeleton key={`th-${i}`} className="h-4 flex-1" />
        ))}
      </div>

      <div className="divide-y divide-slate-100">
        {Array.from({ length: rows }).map((_, rIdx) => (
          <div
            key={`row-${rIdx}`}
            className="flex items-center gap-4 px-5 py-3.5"
          >
            {Array.from({ length: columns }).map((_, cIdx) => (
              <Skeleton
                key={`cell-${rIdx}-${cIdx}`}
                className={cn(
                  "h-4 flex-1",
                  cIdx === 0 ? "w-1/3 flex-none" : ""
                )}
              />
            ))}
          </div>
        ))}
      </div>
      <span className="sr-only">Sedang memuat data...</span>
    </div>
  );
}
