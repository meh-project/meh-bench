| Build | Cache | Total | Runtime | Standard library | Compiler + controller |
| --- | --- | ---: | ---: | ---: | ---: |
| Static | Cold | 70.47 s | 4.65 s | Embedded | 65.79 s |
| Static | Warm | 67.50 s | 2.00 s | Embedded | 65.50 s |
| Dynamic | Cold | 87.74 s | 6.05 s | 25.42 s | 56.27 s |
| Dynamic | Warm | 52.42 s | 6.08 s | 25.41 s | 20.86 s |

Seven samples per cell. Component medians are independent and may not sum to the total median.

| Build | Cache | Total range |
| --- | --- | ---: |
| Static | Cold | 69.60–71.66 s |
| Static | Warm | 66.31–68.55 s |
| Dynamic | Cold | 85.99–89.38 s |
| Dynamic | Warm | 51.71–52.63 s |
