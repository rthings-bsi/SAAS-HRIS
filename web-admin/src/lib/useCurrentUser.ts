"use client";

import { useSyncExternalStore } from "react";
import type { User } from "@/types";

const AUTH_CHANGE_EVENT = "hris-auth-change";
const MANAGE_ROLES = new Set(["owner", "hr", "manager", "superadmin", "super_admin"]);

let cachedRaw: string | null | undefined;
let cachedUser: User | null = null;

function subscribeAuth(callback: () => void) {
  if (typeof window === "undefined") return () => {};
  window.addEventListener("storage", callback);
  window.addEventListener(AUTH_CHANGE_EVENT, callback);
  return () => {
    window.removeEventListener("storage", callback);
    window.removeEventListener(AUTH_CHANGE_EVENT, callback);
  };
}

function getUserSnapshot(): User | null {
  if (typeof window === "undefined") return null;
  const raw = localStorage.getItem("hris_user");
  if (raw === cachedRaw) return cachedUser;
  cachedRaw = raw;
  if (!raw) {
    cachedUser = null;
  } else {
    try {
      cachedUser = JSON.parse(raw) as User;
    } catch {
      cachedUser = null;
    }
  }
  return cachedUser;
}

function getServerUserSnapshot(): User | null {
  return null;
}

const emptySubscribe = () => () => {};

export function useIsClient(): boolean {
  return useSyncExternalStore(emptySubscribe, () => true, () => false);
}

export function notifyAuthChange(): void {
  if (typeof window !== "undefined") {
    window.dispatchEvent(new Event(AUTH_CHANGE_EVENT));
  }
}

export function clearAuthSession(): void {
  if (typeof window !== "undefined") {
    localStorage.removeItem("hris_token");
    localStorage.removeItem("hris_user");
    notifyAuthChange();
  }
}

export function useCurrentUser() {
  const isClient = useIsClient();
  const user = useSyncExternalStore(subscribeAuth, getUserSnapshot, getServerUserSnapshot);
  const role = user?.role?.toLowerCase() ?? "";
  const isEmployee = role === "employee";
  const canManage = MANAGE_ROLES.has(role);

  return { user, isClient, role, isEmployee, canManage };
}
