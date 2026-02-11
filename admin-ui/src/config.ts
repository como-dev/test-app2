import type { AdminConfig } from 'como-admin'

const config: AdminConfig = {
  appName: 'My App',
  auth: {
    cookieLoginEndpoint: '/api/admin/auth/login',
    cookieMeEndpoint: '/api/admin/auth/me',
    logoutEndpoint: '/api/admin/auth/logout',
  },
  nav: {
    extraGroups: [
      // Add app-specific nav groups here
      // { label: 'My Feature', icon: 'pi pi-star', to: '/admin/my-feature' }
    ],
  },
  routes: {
    extra: [
      // Add app-specific admin routes here
    ],
  },
}

export default config
