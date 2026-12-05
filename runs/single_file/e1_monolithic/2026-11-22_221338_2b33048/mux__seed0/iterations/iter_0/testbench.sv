module mux (
    input  logic d0, d1, d2, d3,
    input  logic s1, s0,
    output logic y
);
    logic mux1_out, mux2_out;

    // First 2:1 MUX
    assign mux1_out = s0 ? d1 : d0;
    // Second 2:1 MUX
    assign mux2_out = s0 ? d3 : d2;
    // Final 2:1 MUX
    assign y = s1 ? mux2_out : mux1_out;
endmodule

module tb_mux;
    logic d0, d1, d2, d3;
    logic s1, s0;
    logic y;

    // Instantiate the mux
    mux uut (
        .d0(d0), .d1(d1), .d2(d2), .d3(d3),
        .s1(s1), .s0(s0),
        .y(y)
    );

    // Task to check the output
    task check_output(input logic expected_y, input string test_case);
        if (y !== expected_y) begin
            $fatal(1, "FAIL: %s - Expected y=%b, got y=%b", test_case, expected_y, y);
        end
    endtask

    initial begin
        // Test case 1: s1=0, s0=0, expect y=d0
        d0 = 1; d1 = 0; d2 = 0; d3 = 0; s1 = 0; s0 = 0;
        #1 check_output(d0, "s1=0, s0=0");

        // Test case 2: s1=0, s0=1, expect y=d1
        d0 = 0; d1 = 1; d2 = 0; d3 = 0; s1 = 0; s0 = 1;
        #1 check_output(d1, "s1=0, s0=1");

        // Test case 3: s1=1, s0=0, expect y=d2
        d0 = 0; d1 = 0; d2 = 1; d3 = 0; s1 = 1; s0 = 0;
        #1 check_output(d2, "s1=1, s0=0");

        // Test case 4: s1=1, s0=1, expect y=d3
        d0 = 0; d1 = 0; d2 = 0; d3 = 1; s1 = 1; s0 = 1;
        #1 check_output(d3, "s1=1, s0=1");

        // Test all combinations of inputs
        for (int i = 0; i < 16; i++) begin
            {d0, d1, d2, d3} = i;
            for (int j = 0; j < 4; j++) begin
                {s1, s0} = j;
                #1;
                case ({s1, s0})
                    2'b00: check_output(d0, $sformatf("d0=%b, d1=%b, d2=%b, d3=%b, s1=0, s0=0", d0, d1, d2, d3));
                    2'b01: check_output(d1, $sformatf("d0=%b, d1=%b, d2=%b, d3=%b, s1=0, s0=1", d0, d1, d2, d3));
                    2'b10: check_output(d2, $sformatf("d0=%b, d1=%b, d2=%b, d3=%b, s1=1, s0=0", d0, d1, d2, d3));
                    2'b11: check_output(d3, $sformatf("d0=%b, d1=%b, d2=%b, d3=%b, s1=1, s0=1", d0, d1, d2, d3));
                endcase
            end
        end

        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
