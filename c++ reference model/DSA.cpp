//==================
//     DSA
//==================



//===================
//   Insertion Sort
//===================
#include <iterator>
#include <iostream>

int main(){
    int a{};
    std::cout << "Enter an array of nums";
    std::cin >> a;

    const int n{static_cast<int>(std::size(a))};

    for (int i{1}; i < n; i++){
        if (a[i] < a[i-1]){
            int temp = a[i];
            a[i] = a[i-1];
            int j{i-1};
            for (; j > 0; j--){
                if (temp < a[j-1]){
                    a[j] = a[j-1];
                }else{
                    break;
                }
            }
            a[j] = temp;
        }
    }

    for (int value : a){
        std::cout << value << ' ';
    }
}