export default {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'body-max-line-length': [0, 'always'],
    'type-enum': [2, 'always', ['feat', 'fix', 'refs', 'docs', 'test', 'chore', 'perf', 'ci']],
  },
};
