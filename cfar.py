def cfar(data, guard_cells, reference_len, scale):
    passed = []
    print(guard_cells, reference_len, scale)

    half_reference_len = reference_len // 2
    for index in range(half_reference_len, len(data)-half_reference_len):
        sum_l = 0
        sum_r = 0

        cell_under_test = data[index]

        window_l = data[index-half_reference_len:index-guard_cells]
        assert len(window_l) == half_reference_len-guard_cells
 
        window_r = data[index+guard_cells+1:index+half_reference_len+1]
        assert len(window_r) == half_reference_len-guard_cells

        sum_l = sum(window_l)
        sum_r = sum(window_r)

        avg = (sum_l+sum_r)/2
        maxof = max(sum_l, sum_r)
        minof = min(sum_l, sum_r)

        if cell_under_test > scale*avg:
            passed.append((index, 'avg', cell_under_test))

        if cell_under_test > scale*maxof:
            passed.append((index, 'max', cell_under_test))

        if cell_under_test > scale*minof:
            passed.append((index, 'min', cell_under_test))
    return passed



with open('sim/resources/plt_int_data00.txt') as f:
    data = f.readlines()

data = [float(data) for data in data]
#print(cfar(data, 2, 6, 3))
print(cfar(data, 8, 32, 2))