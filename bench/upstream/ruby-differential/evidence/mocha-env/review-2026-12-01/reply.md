Thanks for the review! I've pushed a commit that addresses all three points:

- The mocks of shareable objects now live in the current `Mockery`, in a Hash that is cleared with its other mocks on teardown, behind `Mockery#mock_impersonating_shareable` and `#reset_mock_impersonating_shareable`. The constant is gone.
- `mock_impersonating` is called in one place for each kind of object.
- The comment is gone. The commit message explains why classes and modules keep using `@mocha`, and a new unit test stubs a frozen shareable object, which can't hold `@mocha` on any Ruby with Ractors. It fails on `main` with a `FrozenError` on Ruby 4.0 too.

The full test suite passes on Ruby 4.0.7 and on Ruby master. I'm happy to squash the two commits if you prefer.
