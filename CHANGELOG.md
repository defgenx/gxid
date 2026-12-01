# Changelog

## [1.0.0](https://github.com/defgenx/gxid/compare/v0.3.0...v1.0.0) (2026-12-01)


### ⚠ BREAKING CHANGES

* **xid:** generate ids that follow the xid specification

### Features

* **xid:** add compare, counter, from_bit_array and to_bit_array ([d43d289](https://github.com/defgenx/gxid/commit/d43d289c49a5a2397b061eae981ae582e948dd68))
* **xid:** generate ids without a process with gxid.new ([d43d289](https://github.com/defgenx/gxid/commit/d43d289c49a5a2397b061eae981ae582e948dd68))


### Bug Fixes

* **ci:** update ci github actions ([5b576c9](https://github.com/defgenx/gxid/commit/5b576c9a282199680bd2f72855b933e472fc2223))
* **xid:** generate ids that follow the xid specification ([d43d289](https://github.com/defgenx/gxid/commit/d43d289c49a5a2397b061eae981ae582e948dd68))

## v0.3.0 - 2024-04-12

* chore(deps): update gleam major version and dependencies
* fix(Readme): update project README
* Do not implement a prefix mecanism anymore
* fix(documentation): Edit comments with wrong information

## v0.2.0 - 2022-11-18

* feat(parser): Add XID parsing (#1)

## v0.1.1 - 2022-11-16

* fix(encode): Fix wrong shift right on first entry
* fix(comment): documentation is now generated as expected
* fix(license): change typo in filename

## v0.1.0 - 2022-11-15

* feat(xid): implement xid generator
