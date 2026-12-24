# Import necessary libraries
library(readr)
library(dplyr)
library(tableone)

# Read the data (https://www.kaggle.com/datasets/davinwijaya/customer-retention)
df <- read_csv("data/marketing_promotion_campaign_uplift_modelling.csv")
## Peep the data
head(df)
## Updating column names
names(df) <- c("recency", "historical_spend", "used_discount", "used_bogo",
              "urbanity", "referral", "channel", "offer", "conversion")
### Fix typo of "Suburban"
df$urbanity <- recode(df$urbanity, "Surburban" = "Suburban")

## Generate a customer ID column as each observation represents a customer
df <- cbind(customer_ID = seq_len(nrow(df)), df)
str(df)
## High level details of each variable
summary(df)
## Checking whether there are missing values in any column
sapply(df, function(x) sum(is.na(x)))
## Number of customers in each offer group
df %>% group_by(offer) %>% 
  summarise(
    number_of_customers = n()
  )

## Balance of each variable across 3 offer types (by average)
df %>% group_by(offer) %>%
  summarise(across(c(recency, historical_spend,
                     used_discount, used_bogo,
                     referral), mean))
## standard mean variance
t1 <- CreateTableOne(vars = c("recency", "historical_spend", "used_discount", "used_bogo",
                              "referral", "urbanity", "channel"),
                     strata = "offer", data = df, test = FALSE,
                     factorVars = c("used_discount", "used_bogo", "referral",
                                    "urbanity", "channel"))
print(t1, smd = TRUE, nonnormal = "historical_spend")


## Transform "No Offer" into control group
df$offer <- relevel(factor(df$offer), ref = "No Offer")
## linear probability model
m <- lm(conversion ~ offer, data = df)   
summary(m)

## Using Discount as the control group, compared with BOGO
df_copy <- df
df_copy$offer <- relevel(factor(df_copy$offer), ref = "Discount")
m2 <- lm(conversion ~ offer, data = df_copy)
summary(m2)

## 
df$channel  <- factor(df$channel)
df$urbanity <- factor(df$urbanity)
df$referral <- factor(df$referral)

## Heterogeneous treatment effects - Different segments
### Does the offer effect differ across different channels?
s1_base <- lm(conversion ~ offer + channel, data = df)
s1 <- lm(conversion ~ offer * channel, data = df) 
anova(s1_base, s1)

### Does the offer effect differ across different region types
s2_base <- lm(conversion ~ offer + urbanity, data = df) 
s2 <- lm(conversion ~ offer * urbanity, data = df) 
anova(s2_base, s2)

### Does the offer effect differ whether they have used a promotion?
### checking the distribution of bogo and discount previous usage
table(df$used_bogo, df$used_discount)
### no 0/0 - we will create only 3 categories for previous promotion usage
df$history <- with(df, ifelse(used_bogo == 1 & used_discount == 1, "Both",
                              ifelse(used_bogo == 1, "BOGO only", "Discount only")))
s3_base <- lm(conversion ~ offer + history, data = df)
s3 <- lm(conversion ~ offer * history, data = df)
anova(s3_base, s3)
summary(s3)

### Does the offer effect differ whether the customer has a referral or not?
s4_base <- lm(conversion ~ offer + referral, data = df) 
s4 <- lm(conversion ~ offer * referral, data = df) 
anova(s4_base, s4)


