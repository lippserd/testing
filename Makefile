LINT_AREAS := lint-bash lint-markdown lint-links lint-actions lint-go lint-python
TEST_AREAS := test-bash
TARGETS := help lint test $(LINT_AREAS) $(TEST_AREAS)

UNKNOWN_GOALS := $(filter-out $(TARGETS),$(MAKECMDGOALS))
ifneq (,$(UNKNOWN_GOALS))
$(error Unknown target: $(firstword $(UNKNOWN_GOALS)). Pass paths with FILES= or TESTS=. Run make help for the targets)
endif

help:
	@echo "Targets: $(TARGETS)"
	@echo "Variables: FILES='PATH...', ONLY_NEW=COMP, TESTS='PATH...', FILTER=NAME"

cli = $(if $(filter command line,$(origin $(1))),$(value $(1)))
shell-quote = '$(subst ','"'"',$(1))'
shell-quote-words = $(foreach word,$(1),$(call shell-quote,$(word)))
normalize-paths = $(patsubst %/,%,$(patsubst ./%,%,$(1)))

FILES_VALUE := $(call normalize-paths,$(call cli,FILES))
ONLY_NEW_VALUE := $(call cli,ONLY_NEW)
TESTS_VALUE := $(call normalize-paths,$(call cli,TESTS))
FILTER_VALUE := $(call cli,FILTER)

GIT := git -c core.quotePath=false
ONLY_NEW_OPTION := $(if $(ONLY_NEW_VALUE),--only-new $(call shell-quote,$(ONLY_NEW_VALUE)))

CHANGED_FILES = $(strip $(shell \
	$(GIT) diff --name-only --diff-filter=d \
		$(call shell-quote,$(ONLY_NEW_VALUE)) -- || echo :error:; \
	$(if $(findstring ..,$(ONLY_NEW_VALUE)),,$(GIT) ls-files --others --exclude-standard)))

selected-files = $(foreach path,$(FILES_VALUE),$(if $(filter .,$(path)),$(1),$(if \
	$(wildcard $(path)/.),$(filter $(path)/%,$(1)),$(path))))

lint-files = $(if $(FILES_VALUE),$(filter $(2),$(call selected-files,$(1))),$(if $(ONLY_NEW_VALUE),$(if \
	$(filter :error:,$(CHANGED_FILES)),$(error Cannot list the files changed by ONLY_NEW=$(ONLY_NEW_VALUE)),$(filter \
	$(CHANGED_FILES),$(1))),$(1)))

header = @printf '==> %s\n' '$@'
skip-without-files = if [ "$$\#" -eq 0 ]; then echo 'No files selected'; exit 0; fi

git-files = $(shell $(GIT) ls-files $(if $(ONLY_NEW_VALUE),--cached --others --exclude-standard) \
	$(1) | sort -u)

BASH_FILES = $(call git-files,'*.bash' '*.bats' '*.sh')
MARKDOWN_FILES = $(call git-files,'*.md')
PYTHON_FILES = $(call git-files,'*.py')
GO_MODULE := gomod
GO_MODULE_FILES = $(call git-files,$(GO_MODULE))
WORKFLOW_FILES = $(call git-files,':(glob).github/workflows/*.yml' ':(glob).github/workflows/*.yaml')

lint: ; @$(MAKE) --no-print-directory -k $(LINT_AREAS)
test: ; @$(MAKE) --no-print-directory -k $(TEST_AREAS)

lint-bash:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(BASH_FILES),%.bash %.bats %.sh)); \
	$(skip-without-files); \
	status=0; \
	shellcheck $(ONLY_NEW_OPTION) "$$@" || status=1; \
	shfmt $(ONLY_NEW_OPTION) -d -i 2 -ci -bn -s "$$@" || status=1; \
	exit $$status

lint-markdown:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(MARKDOWN_FILES),%.md)); \
	$(skip-without-files); \
	markdownlint $(ONLY_NEW_OPTION) "$$@"

lint-links:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(MARKDOWN_FILES),%.md)); \
	$(skip-without-files); \
	lychee --offline --include-fragments "$$@"

lint-actions:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(WORKFLOW_FILES),%.yml %.yaml)); \
	$(skip-without-files); \
	actionlint $(ONLY_NEW_OPTION) "$$@"

lint-go:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(GO_MODULE_FILES),$(GO_MODULE)/%)); \
	$(skip-without-files); \
	cd $(GO_MODULE) || exit; \
	status=0; \
	golint $(ONLY_NEW_OPTION) run ./... || status=1; \
	golint $(ONLY_NEW_OPTION) fmt --diff ./... || status=1; \
	exit $$status

lint-python:
	$(header)
	@set -- $(call shell-quote-words,$(call lint-files,$(PYTHON_FILES),%.py)); \
	$(skip-without-files); \
	status=0; \
	ruff $(ONLY_NEW_OPTION) check "$$@" || status=1; \
	ruff $(ONLY_NEW_OPTION) format --check "$$@" || status=1; \
	ty $(ONLY_NEW_OPTION) check "$$@" || status=1; \
	exit $$status

test-bash:
	$(header)
	@bats --tap --recursive $(if $(FILTER_VALUE),--filter $(call shell-quote,$(FILTER_VALUE))) \
		$(if $(TESTS_VALUE),$(call shell-quote-words,$(TESTS_VALUE)),tests/)

.DEFAULT_GOAL := help
.PHONY: $(TARGETS)
