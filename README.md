# Gra 2048 na AWS EKS

Terraform i Terragrunt tworzą VPC, EKS oraz kontroler ALB. Grę wdraża manifest Kubernetes.
Aplikacja jest dostępna przez publiczny adres ALB, bez własnej domeny i Route 53.

[Dokumentacja projektu w LaTeX](dokumentacja/projekt.tex).

## AWS i wybór konta

Wymagane narzędzia: Terraform `>= 1.14`, Terragrunt `1.x`, AWS CLI v2 i `kubectl`.
W AWS Academy uruchom `Start Lab` i zapisz aktualne poświadczenia w profilu `aws-wsiz-labs`, poza repozytorium.
Role IAM wskazane w `account.hcl` muszą istnieć; konto laboratoryjne korzysta z `LabRole`.
Identyfikator konta laboratoryjnego: `637423629994`.

| Konfiguracja | Profil | Region | Klaster |
|---|---|---|---|
| `live/account-1/us-east-1/dev` | `aws-wsiz-labs` | `us-east-1` | `chmury-a1-dev` |
| `live/account-2/eu-central-1/dev` | `aws-account-2` | `eu-central-1` | `chmury-a2-dev` |

Drugie konto jest przykładem. Przed wdrożeniem uzupełnij jego identyfikator, profil i ARN ról w `account.hcl`.

```sh
export AWS_PROFILE=aws-wsiz-labs
export AWS_REGION=us-east-1
export CLUSTER=chmury-a1-dev
export KUBECONFIG="$HOME/.kube/$AWS_PROFILE.yaml"
STACK=live/account-1/us-east-1/dev
aws sts get-caller-identity --profile "$AWS_PROFILE"
```

## Terragrunt

`modules/` zawiera kod Terraform. `live/` przechowuje konfiguracje kont, regionów i klastrów.
Terragrunt współdzieli konfigurację i ustala zależności: `vpc -> eks -> addons`.

- `account.hcl`: konto AWS, profil i role IAM.
- `region.hcl`: region i strefy dostępności.
- `cluster.hcl`: nazwa klastra, sieć i rozmiar grupy węzłów.

Każda jednostka zapisuje lokalny stan w `.state/<konto>/<region>/<klaster>/<jednostka>/terraform.tfstate`.
Stan jest ignorowany przez Git. Zachowaj jego kopię i nie usuwaj go przed usunięciem zasobów AWS.

## Wdrożenie infrastruktury

Polecenia wykonuj z katalogu głównego projektu. Najpierw sprawdź plan, następnie zastosuj zmiany.

```sh
terragrunt plan  --working-dir "$STACK/vpc"
terragrunt apply --working-dir "$STACK/vpc"
terragrunt plan  --working-dir "$STACK/eks"
terragrunt apply --working-dir "$STACK/eks"
terragrunt plan  --working-dir "$STACK/addons"
terragrunt apply --working-dir "$STACK/addons"
```

Domyślnie działa jeden węzeł `t3.medium` (2 vCPU, 4 GiB RAM) i jedna NAT Gateway.
Nie instalujemy autoscalera. Zasoby naliczają koszty również bez ruchu do gry.
Dla drugiego konta zmień zmienne profilu, regionu, klastra i `STACK` zgodnie z tabelą.

## Wdrożenie gry

```sh
aws eks update-kubeconfig --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --name "$CLUSTER" --kubeconfig "$KUBECONFIG"
kubectl get nodes
kubectl rollout status deployment/aws-load-balancer-controller -n kube-system --timeout=180s
kubectl apply -f k8s/2048.yaml
kubectl rollout status deployment/deployment-2048 -n game-2048 --timeout=180s
kubectl get pods,ingress -n game-2048
```

Powstają dwie repliki gry oraz publiczny Ingress. Poczekaj na utworzenie ALB.
Otwórz adres z kolumny `ADDRESS` z prefiksem `http://`.

## Adres ALB przez AWS CLI

```sh
ALB_ARN=$(aws resourcegroupstaggingapi get-resources \
  --profile "$AWS_PROFILE" --region "$AWS_REGION" \
  --resource-type-filters elasticloadbalancing:loadbalancer \
  --tag-filters "Key=Application,Values=game-2048" "Key=elbv2.k8s.aws/cluster,Values=$CLUSTER" \
  --query 'ResourceTagMappingList[0].ResourceARN' --output text)
if [ -n "$ALB_ARN" ] && [ "$ALB_ARN" != "None" ]; then
  aws elbv2 describe-load-balancers \
    --profile "$AWS_PROFILE" --region "$AWS_REGION" \
    --load-balancer-arns "$ALB_ARN" \
    --query 'LoadBalancers[0].DNSName' --output text
else
  printf 'ALB nie jest jeszcze dostepny. Sprawdz konto i poczekaj na utworzenie zasobu.\n' >&2
fi
```

Jeśli odczyt zwraca `None`, sprawdź wybrane konto i poczekaj na utworzenie ALB.
Gra jest publiczna przez HTTP. AWS CLI i API EKS nadal wymagają poświadczeń IAM.

## Usunięcie zasobów

Najpierw usuń grę i poczekaj na usunięcie ALB, gdy kontroler jeszcze działa.

```sh
kubectl delete -f k8s/2048.yaml
terragrunt destroy --working-dir "$STACK/addons"
terragrunt destroy --working-dir "$STACK/eks"
terragrunt destroy --working-dir "$STACK/vpc"
```

`Stop Lab` może usunąć węzły, pozostawiając niedziałającą grę pod adresem ALB.
Po wznowieniu sesji odnów poświadczenia i sprawdź gotowość węzłów oraz podów.
