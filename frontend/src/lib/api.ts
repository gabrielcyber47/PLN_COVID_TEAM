const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://localhost:8080/api";

export interface UserProfile {
  name: string;
  email: string;
  role: string;
  pictureUrl?: string;
  xp: number;
  level: number;
  rankingOptOut: boolean;
}

export function getGoogleLoginUrl(): string {
  return `${API_URL}/auth/google/login`;
}

export async function apiFetch<T>(path: string, options: RequestInit = {}): Promise<T> {
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
    ...(options.headers as Record<string, string>),
  };

  const res = await fetch(`${API_URL}${path}`, {
    ...options,
    headers,
    credentials: "include",
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    throw new Error(data.detail || data.message || data.error || "Erro ao comunicar com o servidor.");
  }
  return data as T;
}

export async function getCurrentUser(): Promise<UserProfile | null> {
  try {
    return await apiFetch<UserProfile>("/auth/me");
  } catch {
    return null;
  }
}

export async function logoutUser(): Promise<void> {
  await apiFetch("/auth/logout", { method: "POST" });
  if (typeof window !== "undefined") {
    window.dispatchEvent(new Event("pln:logout"));
  }
}
