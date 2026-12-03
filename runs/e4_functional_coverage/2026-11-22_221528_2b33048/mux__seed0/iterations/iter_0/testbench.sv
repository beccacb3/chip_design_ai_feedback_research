module mux(
    input  logic d0, d1, d2, d3,
    input  logic s1, s0,
    output logic y
);
    logic mux1_out, mux2_out;

    // Internal 2:1 multiplexers
    assign mux1_out = s0 ? d1 : d0; // [REQ_STAGE1_MUX] s0_low_path, s0_high_path
    assign mux2_out = s0 ? d3 : d2; // [REQ_STAGE1_MUX] s0_low_path, s0_high_path

    // Final 2:1 multiplexer
    assign y = s1 ? mux2_out : mux1_out; // [REQ_SEL_00_01], [REQ_SEL_10_11]
endmodule

module tb_mux;
    logic d0, d1, d2, d3;
    logic s1, s0;
    logic y;

    // Instantiate the DUT
    mux uut (
        .d0(d0), .d1(d1), .d2(d2), .d3(d3),
        .s1(s1), .s0(s0),
        .y(y)
    );

    // Task to check the output
    task check_output(input logic expected, input string scenario);
        if (y !== expected) begin
            $fatal(1, "FAIL: %s - Expected: %b, Got: %b", scenario, expected, y);
        end
    endtask

    initial begin
        // Test case: s1=0, s0=0, y should be d0
        d0 = 1; d1 = 0; d2 = 0; d3 = 0; s1 = 0; s0 = 0;
        #1 check_output(d0, "[REQ_SEL_00_01] sel_00");

        // Test case: s1=0, s0=1, y should be d1
        d0 = 0; d1 = 1; d2 = 0; d3 = 0; s1 = 0; s0 = 1;
        #1 check_output(d1, "[REQ_SEL_00_01] sel_01");

        // Test case: s1=1, s0=0, y should be d2
        d0 = 0; d1 = 0; d2 = 1; d3 = 0; s1 = 1; s0 = 0;
        #1 check_output(d2, "[REQ_SEL_10_11] sel_10");

        // Test case: s1=1, s0=1, y should be d3
        d0 = 0; d1 = 0; d2 = 0; d3 = 1; s1 = 1; s0 = 1;
        #1 check_output(d3, "[REQ_SEL_10_11] sel_11");

        // Test case: s0=0, check internal mux1_out and mux2_out
        d0 = 1; d1 = 0; d2 = 1; d3 = 0; s0 = 0;
        #1 if (uut.mux1_out !== d0 || uut.mux2_out !== d2) begin
            $fatal(1, "FAIL: [REQ_STAGE1_MUX] s0_low_path - mux1_out: %b, mux2_out: %b", uut.mux1_out, uut.mux2_out);
        end

        // Test case: s0=1, check internal mux1_out and mux2_out
        d0 = 0; d1 = 1; d2 = 0; d3 = 1; s0 = 1;
        #1 if (uut.mux1_out !== d1 || uut.mux2_out !== d3) begin
            $fatal(1, "FAIL: [REQ_STAGE1_MUX] s0_high_path - mux1_out: %b, mux2_out: %b", uut.mux1_out, uut.mux2_out);
        end

        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
