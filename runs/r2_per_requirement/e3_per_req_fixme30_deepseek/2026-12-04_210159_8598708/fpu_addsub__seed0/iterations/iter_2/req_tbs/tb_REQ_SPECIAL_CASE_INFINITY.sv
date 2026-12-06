module tb_REQ_SPECIAL_CASE_INFINITY;
    // DUT interface
    logic clk = 0;
    logic rst = 0;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa = 64'h0;
    logic [63:0] opb = 64'h0;
    logic [63:0] out;
    logic ready;
    
    // Testbench constants
    localparam POS_INF = 64'h7FF0000000000000;
    localparam NEG_INF = 64'hFFF0000000000000;
    localparam QUIET_NAN = 64'h7FF8000000000000;
    localparam SIGNAL_NAN = 64'h7FF0000000000001;
    localparam FINITE_POS = 64'h3FF0000000000000; // 1.0
    localparam FINITE_NEG = 64'hBFF0000000000000; // -1.0
    
    // DUT instantiation
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );
    
    // Clock generation
    always #5 clk = ~clk;
    
    // Helper function to check if value is infinity
    function automatic logic is_inf(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    endfunction
    
    // Helper function to check if value is NaN
    function automatic logic is_nan(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    endfunction
    
    // Task to apply stimulus and check result
    task automatic check_case(
        input [63:0] a,
        input [63:0] b,
        input op,
        input [1:0] rm,
        input [63:0] expected_out,
        input string test_name
    );
        begin
            // Wait for clock edge to avoid races
            @(posedge clk);
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rm;
            enable <= 1;
            
            // Wait for ready signal
            wait(ready === 1);
            
            // Sample output after stable clock edge
            @(posedge clk);
            #1;
            
            // Check result
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected %h, got %h", 
                       test_name, expected_out, out);
            end
            
            // Deassert enable
            enable <= 0;
            @(posedge clk);
        end
    endtask
    
    // Task to check NaN result (any NaN is acceptable)
    task automatic check_nan_case(
        input [63:0] a,
        input [63:0] b,
        input op,
        input [1:0] rm,
        input string test_name
    );
        begin
            // Wait for clock edge to avoid races
            @(posedge clk);
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rm;
            enable <= 1;
            
            // Wait for ready signal
            wait(ready === 1);
            
            // Sample output after stable clock edge
            @(posedge clk);
            #1;
            
            // Check result is NaN
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected NaN, got %h", 
                       test_name, out);
            end
            
            // Deassert enable
            enable <= 0;
            @(posedge clk);
        end
    endtask
    
    // Task to check infinity result (any infinity with correct sign)
    task automatic check_inf_case(
        input [63:0] a,
        input [63:0] b,
        input op,
        input [1:0] rm,
        input logic expected_sign,
        input string test_name
    );
        begin
            // Wait for clock edge to avoid races
            @(posedge clk);
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rm;
            enable <= 1;
            
            // Wait for ready signal
            wait(ready === 1);
            
            // Sample output after stable clock edge
            @(posedge clk);
            #1;
            
            // Check result is infinity with correct sign
            if (!is_inf(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected infinity, got %h", 
                       test_name, out);
            end
            if (out[63] !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected sign %b, got %b", 
                       test_name, expected_sign, out[63]);
            end
            
            // Deassert enable
            enable <= 0;
            @(posedge clk);
        end
    endtask
    
    // Initial block for test sequence
    initial begin
        // Reset sequence
        rst = 1;
        repeat (2) @(posedge clk);
        rst = 0;
        enable = 0;
        repeat (2) @(posedge clk);
        
        // Test 1: opa_infinity - positive infinity + finite number = positive infinity
        check_case(POS_INF, FINITE_POS, 0, 2'b00, POS_INF, "opa_infinity_add_pos");
        
        // Test 2: opa_infinity - negative infinity + finite number = negative infinity
        check_case(NEG_INF, FINITE_POS, 0, 2'b00, NEG_INF, "opa_infinity_add_neg");
        
        // Test 3: opa_infinity - positive infinity - finite number = positive infinity
        check_case(POS_INF, FINITE_POS, 1, 2'b00, POS_INF, "opa_infinity_sub_pos");
        
        // Test 4: opa_infinity - negative infinity - finite number = negative infinity
        check_case(NEG_INF, FINITE_POS, 1, 2'b00, NEG_INF, "opa_infinity_sub_neg");
        
        // Test 5: opb_infinity - finite number + positive infinity = positive infinity
        check_case(FINITE_POS, POS_INF, 0, 2'b00, POS_INF, "opb_infinity_add_pos");
        
        // Test 6: opb_infinity - finite number + negative infinity = negative infinity
        check_case(FINITE_POS, NEG_INF, 0, 2'b00, NEG_INF, "opb_infinity_add_neg");
        
        // Test 7: opb_infinity - finite number - positive infinity = negative infinity
        check_case(FINITE_POS, POS_INF, 1, 2'b00, NEG_INF, "opb_infinity_sub_pos");
        
        // Test 8: opb_infinity - finite number - negative infinity = positive infinity
        check_case(FINITE_POS, NEG_INF, 1, 2'b00, POS_INF, "opb_infinity_sub_neg");
        
        // Test 9: both_infinity - positive infinity + positive infinity = positive infinity
        check_case(POS_INF, POS_INF, 0, 2'b00, POS_INF, "both_infinity_add_pos_pos");
        
        // Test 10: both_infinity - negative infinity + negative infinity = negative infinity
        check_case(NEG_INF, NEG_INF, 0, 2'b00, NEG_INF, "both_infinity_add_neg_neg");
        
        // Test 11: both_infinity - positive infinity - negative infinity = positive infinity
        check_case(POS_INF, NEG_INF, 1, 2'b00, POS_INF, "both_infinity_sub_pos_neg");
        
        // Test 12: both_infinity - negative infinity - positive infinity = negative infinity
        check_case(NEG_INF, POS_INF, 1, 2'b00, NEG_INF, "both_infinity_sub_neg_pos");
        
        // Test 13: both_infinity - positive infinity - positive infinity = NaN (inf - inf)
        check_nan_case(POS_INF, POS_INF, 1, 2'b00, "both_infinity_sub_inf_inf");
        
        // Test 14: both_infinity - negative infinity - negative infinity = NaN (inf - inf)
        check_nan_case(NEG_INF, NEG_INF, 1, 2'b00, "both_infinity_sub_neginf_neginf");
        
        // Test 15: both_infinity - positive infinity + negative infinity = NaN (inf + -inf)
        check_nan_case(POS_INF, NEG_INF, 0, 2'b00, "both_infinity_add_pos_neginf");
        
        // Test 16: both_infinity - negative infinity + positive infinity = NaN (-inf + inf)
        check_nan_case(NEG_INF, POS_INF, 0, 2'b00, "both_infinity_add_neginf_pos");
        
        // Test 17: infinity_result_ready - verify ready signal timing
        begin
            @(posedge clk);
            opa <= POS_INF;
            opb <= FINITE_POS;
            fpu_op <= 0;
            rmode <= 2'b00;
            enable <= 1;
            
            // Check ready is low initially
            @(negedge clk);
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] ready should be low before operation completes");
            end
            
            // Wait for ready
            wait(ready === 1);
            @(posedge clk);
            #1;
            
            // Check output
            if (out !== POS_INF) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: expected %h, got %h", 
                       POS_INF, out);
            end
            
            enable <= 0;
            @(posedge clk);
        end
        
        // Test 18: opa_nan_encoding - NaN + finite = NaN
        check_nan_case(QUIET_NAN, FINITE_POS, 0, 2'b00, "opa_quiet_nan");
        
        // Test 19: opa_nan_encoding - signaling NaN + finite = NaN
        check_nan_case(SIGNAL_NAN, FINITE_POS, 0, 2'b00, "opa_signal_nan");
        
        // Test 20: opb_nan_encoding - finite + NaN = NaN
        check_nan_case(FINITE_POS, QUIET_NAN, 0, 2'b00, "opb_quiet_nan");
        
        // Test 21: opb_nan_encoding - finite + signaling NaN = NaN
        check_nan_case(FINITE_POS, SIGNAL_NAN, 0, 2'b00, "opb_signal_nan");
        
        // Test 22: both NaN - NaN + NaN = NaN
        check_nan_case(QUIET_NAN, SIGNAL_NAN, 0, 2'b00, "both_nan");
        
        // Test 23: infinity with different rounding modes
        check_case(POS_INF, FINITE_POS, 0, 2'b01, POS_INF, "inf_round_zero");
        check_case(POS_INF, FINITE_POS, 0, 2'b10, POS_INF, "inf_round_pos");
        check_case(POS_INF, FINITE_POS, 0, 2'b11, POS_INF, "inf_round_neg");
        
        // Test 24: infinity with negative finite operands
        check_case(POS_INF, FINITE_NEG, 0, 2'b00, POS_INF, "inf_add_neg_finite");
        check_case(NEG_INF, FINITE_NEG, 0, 2'b00, NEG_INF, "neginf_add_neg_finite");
        check_case(POS_INF, FINITE_NEG, 1, 2'b00, POS_INF, "inf_sub_neg_finite");
        check_case(NEG_INF, FINITE_NEG, 1, 2'b00, NEG_INF, "neginf_sub_neg_finite");
        
        // Test 25: infinity with infinity and NaN combinations
        check_nan_case(POS_INF, QUIET_NAN, 0, 2'b00, "inf_add_nan");
        check_nan_case(QUIET_NAN, POS_INF, 0, 2'b00, "nan_add_inf");
        check_nan_case(NEG_INF, SIGNAL_NAN, 1, 2'b00, "neginf_sub_nan");
        
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout");
    end

endmodule
