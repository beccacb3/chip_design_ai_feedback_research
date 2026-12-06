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
            
            // Sample output
            @(negedge clk);
            
            // Check result
            if (out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected %h, got %h", 
                       test_name, expected_out, out);
            end
            
            // Deassert enable
            @(posedge clk);
            enable <= 0;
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
            
            // Sample output
            @(negedge clk);
            
            // Check result is NaN
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: expected NaN, got %h", 
                       test_name, out);
            end
            
            // Deassert enable
            @(posedge clk);
            enable <= 0;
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
        check_case(POS_INF, 64'h3FF0000000000000, 0, 2'b00, POS_INF, "opa_infinity_add");
        
        // Test 2: opa_infinity - negative infinity - finite number = negative infinity
        check_case(NEG_INF, 64'h3FF0000000000000, 0, 2'b00, NEG_INF, "opa_infinity_neg");
        
        // Test 3: opb_infinity - finite number + positive infinity = positive infinity
        check_case(64'h3FF0000000000000, POS_INF, 0, 2'b00, POS_INF, "opb_infinity_add");
        
        // Test 4: opb_infinity - finite number - positive infinity = negative infinity
        check_case(64'h3FF0000000000000, POS_INF, 1, 2'b00, NEG_INF, "opb_infinity_sub");
        
        // Test 5: both_infinity - positive infinity + positive infinity = positive infinity
        check_case(POS_INF, POS_INF, 0, 2'b00, POS_INF, "both_infinity_add_pos");
        
        // Test 6: both_infinity - positive infinity - positive infinity = NaN (inf - inf)
        check_nan_case(POS_INF, POS_INF, 1, 2'b00, "both_infinity_sub_inf");
        
        // Test 7: both_infinity - negative infinity + negative infinity = negative infinity
        check_case(NEG_INF, NEG_INF, 0, 2'b00, NEG_INF, "both_infinity_add_neg");
        
        // Test 8: infinity_result_ready - verify ready signal timing
        begin
            @(posedge clk);
            opa <= POS_INF;
            opb <= 64'h3FF0000000000000;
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
            @(negedge clk);
            
            // Check output
            if (out !== POS_INF) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: expected %h, got %h", 
                       POS_INF, out);
            end
            
            @(posedge clk);
            enable <= 0;
        end
        
        // Test 9: opa_nan_encoding - NaN + finite = NaN
        check_nan_case(QUIET_NAN, 64'h3FF0000000000000, 0, 2'b00, "opa_quiet_nan");
        
        // Test 10: opa_nan_encoding - signaling NaN + finite = NaN
        check_nan_case(SIGNAL_NAN, 64'h3FF0000000000000, 0, 2'b00, "opa_signal_nan");
        
        // Test 11: opb_nan_encoding - finite + NaN = NaN
        check_nan_case(64'h3FF0000000000000, QUIET_NAN, 0, 2'b00, "opb_quiet_nan");
        
        // Test 12: opb_nan_encoding - finite + signaling NaN = NaN
        check_nan_case(64'h3FF0000000000000, SIGNAL_NAN, 0, 2'b00, "opb_signal_nan");
        
        // Test 13: both NaN - NaN + NaN = NaN
        check_nan_case(QUIET_NAN, SIGNAL_NAN, 0, 2'b00, "both_nan");
        
        // Test 14: infinity with different rounding modes
        check_case(POS_INF, 64'h3FF0000000000000, 0, 2'b01, POS_INF, "inf_round_zero");
        check_case(POS_INF, 64'h3FF0000000000000, 0, 2'b10, POS_INF, "inf_round_pos");
        check_case(POS_INF, 64'h3FF0000000000000, 0, 2'b11, POS_INF, "inf_round_neg");
        
        // Test 15: infinity with subtraction operation
        check_case(POS_INF, 64'h3FF0000000000000, 1, 2'b00, POS_INF, "inf_sub_finite");
        check_case(NEG_INF, 64'h3FF0000000000000, 1, 2'b00, NEG_INF, "neginf_sub_finite");
        
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Testbench timeout");
    end

endmodule
