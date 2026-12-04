# Maintaining This Wiki

These pages live in the repository under `docs/wiki/`
and are published to the GitHub wiki automatically on
every push to `main` by `.github/workflows/wiki.yml`.
The wiki is a mirror — never edit pages in the wiki
editor, because the next push overwrites them.

## To change a page

1. Edit the file in `docs/wiki/`.
2. Run the tests: `python3 -m pytest tests/ -v`.
   They check that every internal link resolves and
   that the Next chain is unbroken.
3. Open a pull request. Merging to `main` publishes
   the change.

## The Next chain

Every page in the reading order ends with a Next link
to the following page, and the last page links back to
Home, closing the loop:

Home → The Reference Network → Lab 00 → Lab 01 →
Lab 02 → Lab 03 → Lab 04 → Lab 05 → Lab 06 →
Capstone → Glossary → Troubleshooting → Contributing
→ Roadmap → Maintaining This Wiki → Home.

`Contents`, `Reading Order`, `_Footer`, and `_Sidebar`
are navigation, not part of the chain.

## First run

The wiki's git repository does not exist until the
first page is created in the Wiki tab on GitHub. If the
Publish Wiki workflow fails at the clone step, create
any first page in the Wiki tab and re-run the workflow.

Next: [Home](Home)
