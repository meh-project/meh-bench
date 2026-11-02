| Build | Cache | Total | Runtime | Standard library | Compiler + controller |
| --- | --- | ---: | ---: | ---: | ---: |
| Static | Cold | 70.18 s | 4.60 s | Embedded | 65.33 s |
| Static | Warm | 67.83 s | 1.99 s | Embedded | 65.85 s |
| Dynamic | Cold | 87.06 s | 6.03 s | 25.19 s | 55.90 s |
| Dynamic | Warm | 51.96 s | 6.04 s | 25.18 s | 20.76 s |

Seven samples per cell. Component medians are independent and may not sum to the total median.

| Build | Cache | Total range |
| --- | --- | ---: |
| Static | Cold | 69.75–72.97 s |
| Static | Warm | 66.36–69.48 s |
| Dynamic | Cold | 86.56–89.04 s |
| Dynamic | Warm | 51.89–52.76 s |
