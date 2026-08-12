# Security policy

## Reporting a vulnerability

Do not open a public issue if you discover:

- a path that could expose environment-variable values or credentials;
- a command that could mutate a provider, deployment, DNS, database, payment or messaging system unexpectedly;
- a way to bypass project, provider or environment identity checks;
- real customer data, private endpoints or credentials committed to the repository.

Use GitHub's private **Report a vulnerability** option in the repository Security tab. Include a minimal reproduction using synthetic data. Do not test against a system you do not own or have explicit permission to inspect.

## Supported version

Security fixes apply to the current `main` branch. Earlier copies should update before running the bundled scripts.
