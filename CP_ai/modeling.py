import pandas as pd
import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedKFold,cross_val_score
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier
from sklearn.ensemble import GradientBoostingClassifier
from sklearn.model_selection import GridSearchCV
train= pd.read_csv('train_processed.csv')
print(train.head())
x_train=train.drop('Response',axis=1)
y_train=train['Response']
print(x_train.shape)
print(y_train.shape)
model=LogisticRegression(class_weight="balanced",max_iter=1000)
model.fit(x_train,y_train)
print("model trained")
cv=StratifiedKFold(n_splits=5,shuffle=True,random_state=20)
scores=cross_val_score(model,x_train,y_train,cv=cv,scoring='roc_auc')
print('---------------------------------------------------------')
print("Logistic Regression scores")
print(scores)
print(scores)
print(scores.mean())
print('---------------------------------------------------------')
tree_model=DecisionTreeClassifier(class_weight="balanced",max_depth=5,random_state=20)

tree_scores=cross_val_score(tree_model,x_train,y_train,cv=cv,scoring='roc_auc')
print("Decision tree scores")       
print(tree_scores)
print(tree_scores.mean())
print('---------------------------------------------------------')
rf_model=RandomForestClassifier(n_estimators=100,class_weight="balanced",max_depth=5,random_state=20)
rs_scores=cross_val_score(rf_model,x_train,y_train,cv=cv,scoring='roc_auc')
print("Random Forest scores")
print(rs_scores)
print(rs_scores.mean())
print('---------------------------------------------------------')
gb_model=GradientBoostingClassifier(n_estimators=100,learning_rate=0.1,max_depth=5,random_state=20)
gb_scores=cross_val_score(gb_model,x_train,y_train,cv=cv,scoring='roc_auc')
print("Gradient Boosting scores")
print(gb_scores)
print(gb_scores.mean())
print('---------------------------------------------------------')

param_grid={
    'C':[0.001,0.01,0.1,1,10,100],
    "solver":['lbfgs',"liblinear", "newton-cg" ],
}
grid_search=GridSearchCV(
estimator=LogisticRegression(
class_weight="balanced",max_iter=1000),
param_grid=param_grid,cv=cv,scoring='roc_auc')

grid_search.fit(x_train,y_train)
print('---------------------------------------------------------')
print("Best Parameters: ",grid_search.best_params_)
print("Best ROC_AUC : ",grid_search.best_score_)
best_lr_model = grid_search.best_estimator_

print('---------------------------------------------------------')
rf_param_grid={
    "n_estimators":[50,100,200],
    "max_depth":[3,5,7],
    "min_samples_split":[2,5],
    "min_samples_leaf":[1,2]
}

rf_grid_search=GridSearchCV(estimator=RandomForestClassifier(class_weight="balanced" ,random_state=20),
    param_grid=rf_param_grid,cv=cv,scoring='roc_auc')

rf_grid_search.fit(x_train,y_train)
print("Random Forest Parameters: ",rf_grid_search.best_params_)
print("Random Forest ROC_AUC : ",rf_grid_search.best_score_)
best_rf_model = rf_grid_search.best_estimator_

print('---------------------------------------------------------')


gb_param_grid={
    "n_estimators":[50,100,150],
    "max_depth":[2,3,5],
    "learning_rate":[0.1,0.2,0.3],
}

gb_grid_search=GridSearchCV(estimator=GradientBoostingClassifier(random_state=20),
param_grid=gb_param_grid,cv=cv,scoring='roc_auc')
gb_grid_search.fit(x_train,y_train)
print("Gradient Boosting Parameters: ",gb_grid_search.best_params_)
print("Gradient Boost ROC_AUC : ",gb_grid_search.best_score_)
best_model = gb_grid_search.best_estimator_
print('---------------------------------------------------------')
print("Final Model Comparison")

print("Logistic Regression:", grid_search.best_score_)

print("Random Forest:", rf_grid_search.best_score_)

print("Gradient Boosting:", gb_grid_search.best_score_)

print("Best Model:", best_model)