import models.io.upbound.awsm.eks.v1beta1 as eksv1beta1
import models.io.upbound.awsm.iam.v1beta1 as iamv1beta1
import models.io.upbound.dev.meta.v1alpha1 as metav1alpha1

_items = [
    metav1alpha1.CompositionTest{
        metadata.name: ""
        spec= {
            assertResources: [
                # A plain map, not the typed model: its status can't carry the
                # expression key below. The renderer adds the Synced and
                # Responsive conditions and stamps the wall-clock time, so only
                # the Ready condition is asserted, without its timestamp.
                {
                    apiVersion = "aws.platform.upbound.io/v1alpha1"
                    kind = "PodIdentity"
                    metadata = {
                        name = "configuration-aws-eks-pod-identity"
                    }
                    spec = {
                        parameters = {
                            inlinePolicy = [
                                {
                                    name = "default"
                                    policy = r"""{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Action": [
                "kms:Decrypt",
                "kms:DescribeKey"
            ],
            "Effect": "Allow",
            "Resource": "*"
        }
    ]
}
"""
                                }
                            ]
                            managedPolicyArns = [
                                "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
                            ]
                            providerConfigName = "default"
                            region = "us-west-2"
                            serviceAccount = {
                                name = "my-controller"
                                namespace = "kube-system"
                            }
                        }
                    }
                    status = {
                        podIdentity = {
                            clusterName = "observed-dynamic-cluster-name" # see observedResources setup below
                        }
                        "(conditions[?type == 'Ready'])" = [
                            {
                                message = "Unready resources: iamRole, podIdentityAssociation"
                                reason = "Creating"
                                status = "False"
                                $type = "Ready"
                            }
                        ]
                    }
                }
                iamv1beta1.Role{
                    metadata = {
                        annotations = {
                            "crossplane.io/composition-resource-name" = "iamRole"
                        }
                        generateName = "configuration-aws-eks-pod-identity-"
                        labels = {
                            "crossplane.io/composite" = "configuration-aws-eks-pod-identity"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        forProvider = {
                            assumeRolePolicy = r"""{
    "Version":"2012-10-17",
    "Statement":[
        {
        "Sid":"AllowEksAuthToAssumeRoleForPodIdentity",
        "Effect":"Allow",
        "Principal":{
            "Service":"pods.eks.amazonaws.com"
        },
        "Action":[
            "sts:AssumeRole",
            "sts:TagSession"
        ]
        }
    ]
}"""
                        }
                    }
                }
                eksv1beta1.PodIdentityAssociation{
                    metadata = {
                        annotations = {
                            "crossplane.io/composition-resource-name" = "podIdentityAssociation"
                        }
                        generateName = "configuration-aws-eks-pod-identity-"
                        labels = {
                            "crossplane.io/composite" = "configuration-aws-eks-pod-identity"
                        }
                    }
                    spec = {
                        managementPolicies = ["*"]
                        forProvider = {
                            clusterNameSelector = {
                                matchLabels = {
                                    "crossplane.io/composite" = "configuration-aws-eks-pod-identity"
                                }
                            }
                            namespace = "kube-system"
                            region = "us-west-2"
                            roleArnSelector = {
                                matchControllerRef = True
                            }
                            serviceAccount = "my-controller"
                        }
                        providerConfigRef = {
                            kind = "ProviderConfig"
                            name = "default"
                        }
                    }
                }
            ]
            compositionPath: "apis/podidentities/composition.yaml"
            xrPath: "examples/podidentity/pod-identity-xr.yaml"
            xrdPath: "apis/podidentities/definition.yaml"
            timeoutSeconds: 60
            # The renderer finds an observed resource by name in the XR's
            # namespace; without both it is silently ignored.
            observedResources= [
                eksv1beta1.PodIdentityAssociation{
                    metadata = {
                        annotations = {
                            "crossplane.io/composition-resource-name" = "podIdentityAssociation"
                        }
                        generateName = "configuration-aws-eks-pod-identity-"
                        name = "configuration-aws-eks-pod-identity-podidentityassociation"
                        namespace = "default"
                    }
                    spec = {
                        forProvider = {
                            clusterNameSelector = {
                                matchControllerRef: True
                            }
                            region = "us-west-2"
                        }
                    }
                    status = {
                        atProvider = {
                            clusterName: "observed-dynamic-cluster-name"
                        }
                    }
                }
            ]
            validate: False
        }
    }
]
items= _items
