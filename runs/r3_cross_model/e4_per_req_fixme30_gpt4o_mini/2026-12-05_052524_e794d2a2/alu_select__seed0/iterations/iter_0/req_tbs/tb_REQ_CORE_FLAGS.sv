module tb_REQ_CORE_FLAGS;

    // DUT signals
    reg ctl_alu_core_R;
    reg ctl_alu_core_V;
    reg ctl_alu_core_S;
    wire alu_core_R;
    wire alu_core_V;
    wire alu_core_S;

    // Instantiate the DUT
    alu_select dut (
        .ctl_alu_core_R(ctl_alu_core_R),
        .ctl_alu_core_V(ctl_alu_core_V),
        .ctl_alu_core_S(ctl_alu_core_S),
        .alu_core_R(alu_core_R),
        .alu_core_V(alu_core_V),
        .alu_core_S(alu_core_S)
    );

    // Task to check output against expected value
    task check_output(input logic expected_R, input logic expected_V, input logic expected_S);
        if (alu_core_R !== expected_R) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_R = %0b, got %0b", expected_R, alu_core_R);
        end
        if (alu_core_V !== expected_V) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_V = %0b, got %0b", expected_V, alu_core_V);
        end
        if (alu_core_S !== expected_S) begin
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] Expected alu_core_S = %0b, got %0b", expected_S, alu_core_S);
        end
    endtask

    initial begin
        // Test cases
        // Test case: alu_core_r_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_r_1
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b1, 1'b0, 1'b0);

        // Test case: alu_core_v_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_v_1
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);

        // Test case: alu_core_s_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: alu_core_s_1
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b0, 1'b0, 1'b1);

        // Test case: all_low
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b0, 1'b0);

        // Test case: all_high
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b1, 1'b1);

        // Test case: alternating_0
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b0, 1'b1);

        // Test case: alternating_1
        ctl_alu_core_R = 1'b1; ctl_alu_core_V = 1'b0; ctl_alu_core_S = 1'b1;
        #1 check_output(1'b1, 1'b0, 1'b1);
        ctl_alu_core_R = 1'b0; ctl_alu_core_V = 1'b1; ctl_alu_core_S = 1'b0;
        #1 check_output(1'b0, 1'b1, 1'b0);

        // If all tests pass
        $display("PASS: [REQ_CORE_FLAGS]");
        $finish;
    end

endmodule
