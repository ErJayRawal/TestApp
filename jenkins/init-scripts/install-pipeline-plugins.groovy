import jenkins.model.*
import hudson.*
import hudson.model.*
import jenkins.plugins.*
import java.util.logging.Logger

def logger = Logger.getLogger("install-pipeline-plugins.groovy")

// Required plugins for Pipeline
def requiredPlugins = [
    'workflow-aggregator:358.vba2b_5919ee9b_',
    'workflow-step-api:639.v6eca_cd0c697a_',
    'workflow-cps:3673.v5641b_9d2f2c',
    'workflow-job:1392.v57d_42f474f80',
    'workflow-basic-steps:1045.vf7e7a_139e8cf',
    'workflow-durable-task-step:1348.vfcb_928018c3a_',
    'workflow-scm-step:415.vf34426c4fce7',
    'workflow-support:839.v35e8036cfdcb_',
    'pipeline-model-definition:2.2141.v543_p_p0ee1f1',
    'pipeline-model-api:2.2141.v543_p_p0ee1f1',
    'pipeline-model-extensions:2.2141.v543_p_p0ee1f1',
    'pipeline-stage-step:312.v5a_0333864d5b_',
    'pipeline-input-step:487.v01c3e6039d0e_',
    'pipeline-graph-analysis:202.vd347e0c_9c92',
    'pipeline-rest-api:2.34',
    'pipeline-stage-view:2.34',
    'pipeline-milestone-step:111.v4dce_29038c2c_',
    'pipeline-build-step:2.18',
    'pipeline-utility-steps:2.15.5',
    'credentials-binding:657.v802_2652a_a_52d',
    'git:5.2.1',
    'scm-api:683.v712ea0168f92',
    'structs:338.v848_2239098c1_',
    'workflow-cps-global-lib:2802.v5e2e9b_252719',
    'workflow-multibranch:777.vcfc2a_8c983d1_',
    'blueocean:1.27.1',
    'blueocean-common-api:1.27.1',
    'blueocean-config:1.27.1',
    'blueocean-core-js:1.27.1',
    'blueocean-dashboard:1.27.1',
    'blueocean-display-url:1.27.1',
    'blueocean-events:1.27.1',
    'blueocean-git-pipeline:1.27.1',
    'blueocean-i18n:1.27.1',
    'blueocean-jwt:1.27.1',
    'blueocean-personalization:1.27.1',
    'blueocean-pipeline-api-impl:1.27.1',
    'blueocean-pipeline-scm-api:1.27.1',
    'blueocean-rest-impl:1.27.1',
    'blueocean-web:1.27.1'
]

def jenkinsInstance = Jenkins.getInstance()
def pm = jenkinsInstance.getPluginManager()
def uc = pm.getUpdateCenter()

logger.info("Starting Pipeline plugin installation...")

// Install required plugins
requiredPlugins.each { plugin ->
    def (pluginId, version) = plugin.split(':')
    
    if (!pm.getPlugin(pluginId)) {
        logger.info("Installing plugin: ${pluginId}:${version}")
        
        try {
            def plugin = uc.getPlugin(pluginId, version)
            if (plugin != null) {
                pm.deploy(plugin).get()
                logger.info("Successfully installed: ${pluginId}")
            } else {
                logger.warning("Plugin not found in update center: ${pluginId}")
            }
        } catch (Exception e) {
            logger.severe("Failed to install ${pluginId}: ${e.getMessage()}")
        }
    } else {
        logger.info("Plugin already installed: ${pluginId}")
    }
}

// Wait for plugin installation
logger.info("Waiting for plugins to be installed...")
Thread.sleep(60000) // Wait 60 seconds

// Restart Jenkins to load plugins
logger.info("Restarting Jenkins to load Pipeline plugins...")
jenkinsInstance.doSafeRestart()

logger.info("Pipeline plugin installation completed!")
