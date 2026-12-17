import { describe, expect, it, vi } from 'vitest'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { MemoryRouter } from 'react-router'
import { AuthProvider } from '../lib/auth'
import { LoginPage, RegisterPage } from './Auth'

function wrap(ui: React.ReactNode) {
  return render(
    <QueryClientProvider client={new QueryClient()}>
      <MemoryRouter>
        <AuthProvider>{ui}</AuthProvider>
      </MemoryRouter>
    </QueryClientProvider>,
  )
}

describe('LoginPage', () => {
  it('shows the server error for wrong credentials', async () => {
    vi.spyOn(globalThis, 'fetch').mockResolvedValue(
      new Response(JSON.stringify({ error: 'Incorrect username or password.' }), { status: 400 }),
    )
    wrap(<LoginPage />)
    await userEvent.type(screen.getByLabelText('Username'), 'hana')
    await userEvent.type(screen.getByLabelText('Password'), 'nope')
    await userEvent.click(screen.getByRole('button', { name: 'Log in' }))
    expect(await screen.findByRole('alert')).toHaveTextContent('Incorrect username or password.')
  })
})

describe('RegisterPage', () => {
  it('validates before calling the API', async () => {
    const fetchMock = vi.spyOn(globalThis, 'fetch')
    wrap(<RegisterPage />)
    await userEvent.click(screen.getByRole('radio', { name: /Offer my skills/ }))
    await userEvent.type(screen.getByLabelText('Username'), 'ab')
    await userEvent.type(screen.getByLabelText('Password'), 'short')
    await userEvent.click(screen.getByRole('button', { name: 'Create account' }))
    expect(screen.getByText('Use at least 3 characters.')).toBeInTheDocument()
    expect(screen.getByText('Use at least 8 characters.')).toBeInTheDocument()
    expect(screen.getByText('Customers need a number to reach you.')).toBeInTheDocument()
    expect(fetchMock).not.toHaveBeenCalled()
  })
})
