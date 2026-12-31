const { join } = require('node:path')

const { parseDocument } = require('yaml')
const jsRelease = require('@nx/js/src/release/version-actions')

const JsVersionActions = jsRelease.default ?? jsRelease

class VxVersionActions extends JsVersionActions {
  isSwiftPackage(tree) {
    const { root } = this.projectGraphNode.data
    return (
      tree.exists(join(root, 'Package.swift')) &&
      !tree.exists(join(root, 'package.json'))
    )
  }

  async readCurrentVersionOfDependency(tree, ...args) {
    // vx-bot/NOTE: Local Swift products share the repo tag and have no npm dependency ranges.
    if (this.isSwiftPackage(tree)) {
      return { currentVersion: null, dependencyCollection: null }
    }
    return super.readCurrentVersionOfDependency(tree, ...args)
  }

  async readCurrentVersionFromSourceManifest(tree) {
    if (!this.isSwiftPackage(tree)) {
      return super.readCurrentVersionFromSourceManifest(tree)
    }

    // vx-bot/NOTE: SwiftPM reads the Git tag. Bootstrap from the private workspace version before the first tag exists.
    const manifestPath = 'vx/package.json'
    const { version } = JSON.parse(tree.read(manifestPath, 'utf-8'))
    return { manifestPath, currentVersion: version }
  }

  async updateProjectVersion(tree, newVersion) {
    const logMessages = await super.updateProjectVersion(tree, newVersion)
    const vxConfigPath = join(this.projectGraphNode.data.root, 'vx.app.yaml')

    if (!tree.exists(vxConfigPath)) {
      return logMessages
    }

    const document = parseDocument(tree.read(vxConfigPath, 'utf-8'))
    if (document.errors.length) throw document.errors[0]
    document.setIn(['core', 'version'], newVersion)
    tree.write(vxConfigPath, document.toString())

    return [
      ...logMessages,
      `✍️  New version ${newVersion} written to Vx app config: ${vxConfigPath}`
    ]
  }
}

module.exports = VxVersionActions
module.exports.afterAllProjectsVersioned = jsRelease.afterAllProjectsVersioned
