# Pipeline Plugin Verification Guide

## 🎯 Current Status
✅ **Jenkins**: Running at http://localhost:8081/
✅ **Pipeline Plugins**: Installed via plugins-pipeline.txt
✅ **Ready for Pipeline Jobs**: Should be available now

## 🚀 Step 1: Verify Pipeline Plugin Installation

### Access Jenkins
1. Open http://localhost:8081/ in your browser
2. Login with your credentials

### Check Plugin Installation
1. Click **"Manage Jenkins"** on the left sidebar
2. Click **"Plugins"**
3. Click **"Installed"** tab
4. Look for these plugins:
   - ✅ **Pipeline** (workflow-aggregator)
   - ✅ **Pipeline: Stage View** (pipeline-stage-view)
   - ✅ **Blue Ocean** (blueocean)
   - ✅ **Pipeline: Groovy** (workflow-cps)

### Alternative Check
1. Click **"New Item"** on the left sidebar
2. You should see **"Pipeline"** as an option
3. If you see "Pipeline", the plugin is installed! 🎉

## 🚀 Step 2: Create Your First Pipeline Job

### Create Pipeline Job
1. Click **"New Item"**
2. Enter name: **"Test-Hello-World"**
3. Select **"Pipeline"**
4. Click **"OK"**

### Configure Pipeline
1. Scroll down to **"Pipeline"** section
2. Select **"Pipeline script"**
3. Enter this simple pipeline:

```groovy
pipeline {
    agent any
    
    stages {
        stage('Hello') {
            steps {
                echo 'Hello World! 🌍'
                echo 'Pipeline is working! 🎉'
            }
        }
        
        stage('System Info') {
            steps {
                echo 'Java Version:'
                sh 'java -version'
                echo 'Current Directory:'
                sh 'pwd'
                echo 'User:'
                sh 'whoami'
            }
        }
    }
    
    post {
        always {
            echo 'Pipeline completed! ✅'
        }
        success {
            echo 'Success! 🎉'
        }
        failure {
            echo 'Failed! ❌'
        }
    }
}
```

4. Click **"Save"**

### Run Pipeline
1. Click **"Build Now"**
2. Click on the running build to see the console output
3. Watch the stages complete:
   - ✅ Hello
   - ✅ System Info
   - ✅ Post Actions

## 🚀 Step 3: Create TestApp Deployment Pipeline

### Create TestApp Pipeline
1. Click **"New Item"**
2. Name: **"TestApp-DockerDesktop"**
3. Select **"Pipeline"**
4. Click **"OK"**

### Configure TestApp Pipeline
1. In Pipeline section, select **"Pipeline script"**
2. Copy and paste the content from `jenkins/Jenkinsfile-docker-desktop`
3. Click **"Save"**

### Run TestApp Pipeline
1. Click **"Build Now"**
2. Monitor the build progress
3. Verify deployment at http://localhost:30080

## 🎯 Expected Results

### Test Pipeline Should Show:
```
Started by user admin
[Pipeline] Start of Pipeline
[Pipeline] node
Running on Jenkins
[Pipeline] {
[Pipeline] stage
[Pipeline] { (Hello) }
[Pipeline] echo
Hello World! 🌍
[Pipeline] echo
Pipeline is working! 🎉
[Pipeline] }
[Pipeline] stage
[Pipeline] { (System Info) }
[Pipeline] sh
+ java -version
openjdk version "17.0.18" 2023-01-17
[Pipeline] sh
+ pwd
/var/jenkins_home/workspace/Test-Hello-World
[Pipeline] sh
+ whoami
jenkins
[Pipeline] }
[Pipeline] }
[Pipeline] // node
[Pipeline] End of Pipeline
Finished: SUCCESS
```

### TestApp Pipeline Should:
1. ✅ Build Docker image
2. ✅ Deploy to Kubernetes
3. ✅ Verify deployment
4. ✅ Show access URLs

## 🐛 Troubleshooting

### Pipeline Option Not Available:
1. **Check plugins**: Go to Manage Jenkins → Plugins → Installed
2. **Look for**: "Pipeline" in the list
3. **If missing**: Install manually via UI (see install-pipeline-plugins-manual.md)

### Pipeline Job Fails:
1. **Check console output** for error messages
2. **Verify Docker daemon** is running
3. **Check kubectl** is available in Jenkins container
4. **Verify permissions** for Docker socket

### Docker Build Fails:
1. **Check Docker daemon**: `docker info`
2. **Check Dockerfile**: `ls -la Dockerfile`
3. **Check context**: Verify you're in the right directory

### Kubernetes Commands Fail:
1. **Check cluster**: `kubectl cluster-info`
2. **Check namespace**: `kubectl get namespace home-ai`
3. **Check permissions**: Verify Jenkins can access kubectl

## 📊 Verification Commands

### Check Jenkins Status:
```bash
docker-compose ps jenkins
docker-compose logs jenkins --tail=20
```

### Check Plugin Installation:
```bash
# Access Jenkins UI and check plugins
# Or check logs for plugin installation
docker-compose logs jenkins | grep -i plugin
```

### Test Pipeline Creation:
1. Create a simple "Hello World" pipeline
2. Run it to verify Jenkins Pipeline works
3. Then proceed with TestApp deployment

## 🎉 Success Indicators

✅ **Pipeline Plugin Installed**: "Pipeline" option available in "New Item"
✅ **Test Pipeline Works**: Hello World pipeline runs successfully
✅ **TestApp Pipeline Runs**: Deployment pipeline completes
✅ **Application Deployed**: TestApp accessible at http://localhost:30080

## 📱 Quick Access

- **Jenkins**: http://localhost:8081/
- **TestApp**: http://localhost:30080
- **Pipeline Jobs**: Available in Jenkins dashboard

## 🚀 Next Steps

1. **Verify Pipeline Plugin**: Check that "Pipeline" is available
2. **Create Test Pipeline**: Run Hello World pipeline
3. **Deploy TestApp**: Run the TestApp deployment pipeline
4. **Monitor Application**: Check http://localhost:30080
5. **Customize Pipeline**: Add your own stages and logic

---

**Your Jenkins should now have Pipeline capabilities!** 🎉

If Pipeline option is still not available, follow the manual installation guide in `install-pipeline-plugins-manual.md`.
