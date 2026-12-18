{ yq_assert }:
[
  {
    name = "traefik-latest";
    suites = [ "charts" ];
    spec = "hex.k8s.traefik.version.latest {}";
    check = ''
      ${yq_assert ''select(.kind == "Deployment") | .metadata.name == "traefik" and .metadata.namespace == "traefik" and .spec.replicas == 3'' "Traefik latest did not render its expected Deployment"}
      ${yq_assert ''select(.kind == "Service") | .metadata.name == "traefik" and .metadata.annotations."service.beta.kubernetes.io/aws-load-balancer-scheme" == "internet-facing" and .metadata.annotations.source == "hex"'' "Traefik latest did not render its expected Service annotations"}
    '';
  }
  {
    name = "traefik-latest-extra-values";
    suites = [ "charts" ];
    spec = ''
      hex.k8s.traefik.version.latest {
        internal = true;
        extraValues.service.spec.externalTrafficPolicy = "Local";
      }
    '';
    check = ''
      ${yq_assert ''select(.kind == "Service") | .metadata.name == "traefik-internal" and .spec.externalTrafficPolicy == "Local"'' "Traefik extraValues.service.spec.externalTrafficPolicy was not applied"}
      ${yq_assert ''select(.kind == "Service") | .metadata.annotations."cloud.google.com/load-balancer-type" == "Internal" and .metadata.annotations."service.beta.kubernetes.io/aws-load-balancer-internal" == "true" and .metadata.annotations."service.beta.kubernetes.io/aws-load-balancer-scheme" == "internal" and .metadata.annotations.source == "hex"'' "Traefik internal service.annotations did not survive extraValues merge"}
    '';
  }
  {
    name = "traefik-latest-options";
    suites = [ "charts" ];
    spec = ''
      hex.k8s.traefik.version.latest {
        kind = "DaemonSet";
        externalTrafficPolicy = "Local";
        externalIPs = [ "192.0.2.10" ];
      }
    '';
    check = ''
      ${yq_assert ''select(.kind == "DaemonSet") | .metadata.name == "traefik" and .metadata.namespace == "traefik"'' "Traefik kind = DaemonSet did not render a DaemonSet"}
      ${yq_assert ''select(.kind == "Service") | .spec.externalTrafficPolicy == "Local" and .spec.externalIPs[0] == "192.0.2.10"'' "Traefik service spec parameters were not applied"}
    '';
  }
  {
    name = "traefik-v26-1-0";
    suites = [ "charts" ];
    spec = "hex.k8s.traefik.version.v26-1-0 {}";
    check = ''
      ${yq_assert ''select(.kind == "Deployment") | .metadata.name == "traefik" and .spec.replicas == 3'' "Traefik v26.1.0 did not render its expected Deployment"}
      ${yq_assert ''select(.kind == "Service") | .metadata.name == "traefik" and .metadata.annotations.source == "hex"'' "Traefik v26.1.0 did not render its expected Service"}
    '';
  }
  {
    name = "traefik-v33-0-0";
    suites = [ "charts" ];
    spec = "hex.k8s.traefik.version.v33-0-0 {}";
    check = ''
      ${yq_assert ''select(.kind == "Deployment") | .metadata.name == "traefik" and .spec.replicas == 3'' "Traefik v33.0.0 did not render its expected Deployment"}
      ${yq_assert ''select(.kind == "Service") | .metadata.name == "traefik" and .metadata.annotations.source == "hex"'' "Traefik v33.0.0 did not render its expected Service"}
    '';
  }
  {
    name = "traefik-v41-6-0";
    suites = [ "charts" ];
    spec = "hex.k8s.traefik.version.v41-6-0 {}";
    check = ''
      ${yq_assert ''select(.kind == "Deployment") | .metadata.name == "traefik" and .spec.replicas == 3'' "Traefik v41.6.0 did not render its expected Deployment"}
      ${yq_assert ''select(.kind == "Service") | .metadata.name == "traefik" and .metadata.annotations.source == "hex"'' "Traefik v41.6.0 did not render its expected Service"}
    '';
  }
  {
    name = "traefik-ingress-route-default";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
      }
    '';
    expectedDocuments = 1;
    check = ''
      ${yq_assert ''.kind == "IngressRoute" and .metadata.annotations."kubernetes.io/ingress.class" == "traefik-internal" and .metadata.annotations.source == "hex"'' "Default IngressRoute did not render its expected ingress class annotation"}
      ${yq_assert ''.spec | has("ingressClassName") | not'' "Default IngressRoute unexpectedly rendered spec.ingressClassName"}
    '';
  }
  {
    name = "traefik-ingress-route-class-spec";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
        internal = false;
        classField = "spec";
      }
    '';
    expectedDocuments = 1;
    check = ''
      ${yq_assert ''.spec.ingressClassName == "traefik"'' "IngressRoute with classField = spec did not render spec.ingressClassName = traefik"}
      ${yq_assert ''(.metadata.annotations | has("kubernetes.io/ingress.class") | not) and .metadata.annotations.source == "hex"'' "IngressRoute with classField = spec unexpectedly rendered kubernetes.io/ingress.class annotation"}
    '';
  }
  {
    name = "traefik-ingress-route-class-spec-internal";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
        internal = true;
        classField = "spec";
      }
    '';
    expectedDocuments = 1;
    check = ''
      ${yq_assert ''.spec.ingressClassName == "traefik-internal"'' "Internal IngressRoute with classField = spec did not render spec.ingressClassName = traefik-internal"}
      ${yq_assert ''(.metadata.annotations | has("kubernetes.io/ingress.class") | not) and .metadata.annotations.source == "hex"'' "Internal IngressRoute with classField = spec unexpectedly rendered kubernetes.io/ingress.class annotation"}
    '';
  }
  {
    name = "traefik-ingress-route-class-both";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
        internal = false;
        classField = "both";
      }
    '';
    expectedDocuments = 1;
    check = ''
      ${yq_assert ''.metadata.annotations."kubernetes.io/ingress.class" == "traefik" and .spec.ingressClassName == "traefik" and .metadata.annotations.source == "hex"'' "IngressRoute with classField = both did not render both ingress class fields"}
    '';
  }
  {
    name = "traefik-ingress-route-extra-spec-override";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
        classField = "spec";
        extraSpec.ingressClassName = "custom-traefik";
      }
    '';
    expectedDocuments = 1;
    check = ''
      ${yq_assert ''.spec.ingressClassName == "custom-traefik" and (.metadata.annotations | has("kubernetes.io/ingress.class") | not)'' "IngressRoute extraSpec did not override spec.ingressClassName"}
    '';
  }
  {
    name = "traefik-ingress-route-invalid-class-field";
    suites = [ "fast" ];
    spec = ''
      hex.k8s.traefik.ingress_route.build {
        name = "app";
        domain = "app.example.com";
        classField = "invalid";
      }
    '';
    expectFailure = "traefik.ingress_route: classField must be one of";
  }
]
