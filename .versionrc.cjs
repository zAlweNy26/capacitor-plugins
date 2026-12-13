const { createRequire } = require('node:module')

const repositoryUrl = 'https://github.com/zAlweNy26/capacitor-plugins'

const commitAndTagVersionRequire = createRequire(
  require.resolve('commit-and-tag-version'),
)
const Handlebars = commitAndTagVersionRequire('handlebars')

Handlebars.registerHelper('indent', (text) =>
  text.replace(/^(?=.)/gm, '  '),
)

const commitPartial = `*{{#if scope}} **{{scope}}:**
{{~/if}} {{#if subject}}
  {{~subject}}
{{~else}}
  {{~header}}
{{~/if}}

{{~!-- commit link --}}{{~#if hash}} {{#if @root.linkReferences~}}
  ([{{shortHash}}](${repositoryUrl}/commit/{{hash}}))
{{~else}}
  {{~shortHash}}
{{~/if}}{{~/if}}

{{~!-- commit references --}}
{{~#if references~}}
  , closes
  {{~#each references}} {{#if @root.linkReferences~}}
    [
    {{~#if this.owner}}
      {{~this.owner}}/
    {{~/if}}
    {{~this.repository}}{{this.prefix}}{{this.issue}}](${repositoryUrl}/issues/{{issue}})
  {{~else}}
    {{~#if this.owner}}
      {{~this.owner}}/
    {{~/if}}
    {{~this.repository}}{{this.prefix}}{{this.issue}}
  {{~/if}}{{/each}}
{{~/if}}

{{~#if body}}

{{indent body}}
{{~/if}}


`

module.exports = {
  writerOpts: {
    commitPartial,
  },
}
