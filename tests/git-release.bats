# shellcheck shell=bash

source "$BATS_TEST_DIRNAME/test_util.sh"

setup_file() {
	test_util.setup_file
	test_util.install_command release
}

setup() {
	test_util.cd_test

	test_util.git_init
	printf '%s\n' 'initial' > file
	git add file
	git commit -m 'Initial commit'

	remote_dir="$BATS_TEST_TMPDIR/remote.git"
	git init --bare --initial-branch main "$remote_dir"
	git remote add origin "$remote_dir"
	git push -u origin main
}

@test "rejects extra positional arguments before creating a release" {
	run git release 1.0.0 unexpected
	assert_failure
	assert_output --partial "only one release tag may be specified"

	run git tag --list
	assert_output ''
}

@test "requires a value for options that take an argument" {
	run git release -m
	assert_failure
	assert_output --partial "option '-m' requires a value"
}

@test "preserves hook argument boundaries after the separator" {
	cat > .git/hooks/pre-release <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > pre-release-args
EOF
	cat > .git/hooks/post-release <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > post-release-args
EOF
	chmod +x .git/hooks/pre-release .git/hooks/post-release

	run git release 1.0.0 -- "two words" '*'
	assert_success

	run cat pre-release-args
	assert_output "$(printf '1.0.0\ntwo words\n*')"

	run cat post-release-args
	assert_output "$(printf '1.0.0\ntwo words\n*')"
}
