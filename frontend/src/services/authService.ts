import type { User } from '@/types/user'
import { apiFetch } from '@/services/api'

// Creates an account and logs straight in
export function signUp(email: string, password: string): Promise<User> {
  return apiFetch('/users', { method: 'POST', body: { user: { email, password } } })
}

// Logs in; a wrong email or password throws an ApiError with status 401
export function logIn(email: string, password: string): Promise<User> {
  return apiFetch('/session', {
    method: 'POST',
    body: { email, password },
    skipUnauthorizedHandler: true,
  })
}

// Who's logged in right now, from the login cookie; throws an ApiError with status 401 if nobody is
export function getCurrentUser(): Promise<User> {
  return apiFetch('/session', { skipUnauthorizedHandler: true })
}

export function logOut(): Promise<void> {
  return apiFetch('/session', { method: 'DELETE' })
}
