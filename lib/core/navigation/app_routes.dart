enum AppRoutes {
  init('init-loader', '/init-loader'),
  createRule('create-rule', 'create-rule'),
  rules('rules', 'rules'),
  routingFirst('routing', 'routing'),
  routingEmpty('routing-empty', 'routing-empty'),
  network('network', 'network'),
  notifications('notifications', 'notifications'),
  main('main', '/main'),
  changeEmail('change-email', 'change-email'),
  changePassword('change-password', 'change-password'),
  language('language', 'language'),
  profile('profile', 'profile'),
  settings('settings', 'settings'),
  dashboard('dashboard', '/dashboard'),
  welcome('welcome', '/welcome'),
  registrationByEmail('registration-by-email', '/registration-by-email'),
  loginByEmail('login-by-email', '/login-by-email'),
  webview('webview', '/webview'),
  resetPassword('reset-password', '/reset-password'),
  referral('referral', 'referral'),
  enterCode('enter-code', 'enter-code'),
  routerSetup('router-setup', 'router-setup'),
  subscription('subscription', 'subscription'),
  servers('servers', 'servers'),
  acceptVpnPrivacyPolicy('accept-vpn-privacy-policy', '/accept-vpn-privacy-policy');

  final String name;
  final String path;

  const AppRoutes(this.name, this.path);
}
