# Manual Pipeline Plugin Installation Guide

## 🎯 Problem
Pipeline plugin is not available in Jenkins - we need to install it manually.

## 🚀 Solution Options

### Option 1: Install via Jenkins UI (Recommended)

1. **Access Jenkins**
   - Open http://localhost:8081/ in your browser
   - Login with your credentials

2. **Navigate to Plugin Manager**
   - Click **"Manage Jenkins"** on the left sidebar
   - Click **"Plugins"**

3. **Install Pipeline Plugins**
   - Click **"Available plugins"** tab
   - Search for and install these plugins:
     - **Pipeline** (workflow-aggregator)
     - **Pipeline: Stage View** (pipeline-stage-view)
     - **Blue Ocean** (blueocean)
     - **Pipeline: Groovy** (workflow-cps)
     - **Pipeline: Multibranch** (workflow-multibranch)
     - **Pipeline: Basic Steps** (workflow-basic-steps)
     - **Pipeline: SCM Step** (workflow-scm-step)
     - **Pipeline: Utility Steps** (pipeline-utility-steps)

4. **Installation Steps**
   - Select the plugins listed above
   - Click **"Install without restart"**
   - Wait for installation to complete
   - Click **"Restart Jenkins when no jobs are running"** when prompted

### Option 2: Install via Jenkins CLI

1. **Download Jenkins CLI**
   ```bash
   curl http://localhost:8081/jnlpJars/jenkins-cli.jar -o jenkins-cli.jar
   ```

2. **Install Plugins**
   ```bash
   java -jar jenkins-cli.jar -s http://localhost:8081/ install-plugin workflow-aggregator
   java -jar jenkins-cli.jar -s http://localhost:8081/ install-plugin pipeline-stage-view
   java -jar jenkins-cli.jar -s http://localhost:8081/ install-plugin blueocean
   ```

3. **Restart Jenkins**
   ```bash
   java -jar jenkins-cli.jar -s http://localhost:8081/ safe-restart
   ```

### Option 3: Update Docker Configuration

1. **Create plugins.txt file**
   ```
   workflow-aggregator:358.vba2b_5919ee9b_
   pipeline-stage-view:2.34
   blueocean:1.27.1
   workflow-cps:3673.v5641b_9d2f2c
   workflow-basic-steps:1045.vf7e7a_139e8cf
   workflow-scm-step:415.vf34426c4fce7
   ```

2. **Update docker-compose.yml**
   ```yaml
   volumes:
     - jenkins_data:/var/jenkins_home
     - /var/run/docker.sock:/var/run/docker.sock
     - ./jenkins/plugins.txt:/usr/share/jenkins/ref/plugins.txt
   ```

3. **Restart Jenkins**
   ```bash
   docker-compose restart jenkins
   ```

## 🎯 Required Plugins List

### Core Pipeline Plugins:
- ✅ **workflow-aggregator** - Main Pipeline plugin
- ✅ **pipeline-stage-view** - Pipeline visualization
- ✅ **blueocean** - Modern UI for pipelines
- ✅ **workflow-cps** - Groovy CPS execution engine
- ✅ **workflow-basic-steps** - Basic pipeline steps
- ✅ **workflow-scm-step** - SCM integration
- ✅ **workflow-multibranch** - Multibranch pipelines

### Additional Useful Plugins:
- ✅ **pipeline-utility-steps** - Utility functions
- ✅ **git** - Git integration
- ✅ **credentials-binding** - Credential management
- ✅ **docker-workflow** - Docker integration
- ✅ **kubernetes** - Kubernetes integration

## 🚀 Verification

### Check Plugin Installation:
1. Go to **Manage Jenkins** → **Plugins** → **Installed**
2. Look for "Pipeline" in the list
3. Verify these plugins are installed:
   - Pipeline
   - Pipeline: Stage View
   - Blue Ocean

### Test Pipeline Creation:
1. Click **"New Item"**
2. You should see **"Pipeline"** as an option
3. If Pipeline is available, installation was successful!

## 🔄 After Installation

### Create Your First Pipeline:
1. **New Item** → **"Pipeline"**
2. Name: **"TestApp-Pipeline"**
3. Pipeline script:
   ```groovy
   pipeline {
       agent any
       stages {
           stage('Hello') {
               steps {
                   echo 'Hello World!'
               }
           }
       }
   }
   ```
4. Click **"Build Now"** to test

### Import TestApp Pipeline:
1. Use the script from `jenkins/Jenkinsfile-docker-desktop`
2. Configure with your Git repository
3. Run the pipeline

## 🐛 Troubleshooting

### Plugin Installation Fails:
1. Check Jenkins logs: `docker-compose logs jenkins`
2. Ensure sufficient disk space
3. Try installing one plugin at a time
4. Restart Jenkins between installations

### Pipeline Option Not Available:
1. Verify all required plugins are installed
2. Restart Jenkins completely
3. Check plugin dependencies

### Jenkins Won't Start:
1. Check docker-compose logs
2. Verify plugin compatibility
3. Remove problematic plugins from plugins.txt

## 📞 Quick Commands

### Jenkins Status:
```bash
docker-compose ps
docker-compose logs jenkins
```

### Restart Jenkins:
```bash
docker-compose restart jenkins
```

### Access Jenkins:
```
http://localhost:8081/
```

## 🎉 Success Indicators

✅ **Pipeline plugin installed** - "Pipeline" option available in "New Item"
✅ **Blue Ocean installed** - Blue Ocean link appears in sidebar
✅ **Pipeline jobs can be created** - You can create pipeline jobs
✅ **TestApp pipeline works** - Your deployment pipeline runs successfully

---

**Next Steps:**
1. Install plugins using Option 1 (UI method)
2. Restart Jenkins
3. Create your first pipeline job
4. Test with TestApp deployment script

**Your Jenkins will be ready for Pipeline jobs after plugin installation!** 🚀
