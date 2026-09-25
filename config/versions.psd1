@{
    # Actual host tool versions verified in Phase 2A.
    Tools = @{
        DockerDesktop = '4.91.0.239619'
        DockerCli     = '29.8.0'
        Kubectl       = '1.36.1'
        Helm          = '3.22.0'
        Minikube      = '1.39.0'
    }
    # Official Windows amd64 release-asset SHA-256 values.
    Checksums = @{
        HelmWindowsAmd64Zip    = '899615865726d39f9b245e71e848c5bf4adc7ed33a8c43ede660facb48151b43'
        MinikubeWindowsAmd64  = '776386465ded2cf610ae397fe302de32c44d12134b5ce7ce98ab05bd7713b360'
    }
    # Select chart versions only in their approved installation phases.
    Charts = @{
        Controller = '0.14.2'
        RunnerSet  = 'UNRESOLVED'
    }
}
