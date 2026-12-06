module tb_REQ_OPERAND_SELECTION;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // Instantiate the DUT
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        opa = 64'b0;
        opb = 64'b0;
        fpu_op = 3'b000;
        #(CLK_PERIOD);
        
        rst = 0;
        #(CLK_PERIOD);

        // Test cases
        test_operand_selection(64'h4000000000000000, 64'h3FF0000000000000); // a > b
        test_operand_selection(64'h3FF0000000000000, 64'h4000000000000000); // a < b
        test_operand_selection(64'h4000000000000000, 64'h4000000000000000); // a == b

        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

    // Task to test operand selection
    task test_operand_selection(input [63:0] a, input [63:0] b);
        begin
            opa = a;
            opb = b;
            enable = 1;
            fpu_op = 3'b000; // Assuming a default operation code

            // Wait for the next clock edge
            #(CLK_PERIOD);
            enable = 0;

            // Wait for another clock edge to allow DUT to settle
            #(CLK_PERIOD);

            // Check the selection of operands
            if (a > b) begin
                #(CLK_PERIOD); // Additional wait for DUT to settle
                if (dut.exponent_large !== extract_exponent(a) || 
                    dut.diff_2 !== extract_mantissa(a) || // Corrected to diff_2
                    dut.exponent_small !== extract_exponent(b) || 
                    dut.diff_2 !== extract_mantissa(b)) // Corrected to diff_2
                begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a > b selection failed");
                end
            end else if (a < b) begin
                #(CLK_PERIOD); // Additional wait for DUT to settle
                if (dut.exponent_large !== extract_exponent(b) || 
                    dut.diff_2 !== extract_mantissa(b) || // Corrected to diff_2
                    dut.exponent_small !== extract_exponent(a) || 
                    dut.diff_2 !== extract_mantissa(a)) // Corrected to diff_2
                begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a < b selection failed");
                end
            end else begin
                #(CLK_PERIOD); // Additional wait for DUT to settle
                if (dut.exponent_large !== extract_exponent(a) || 
                    dut.diff_2 !== extract_mantissa(a) || // Corrected to diff_2
                    dut.exponent_small !== extract_exponent(b) || 
                    dut.diff_2 !== extract_mantissa(b)) // Corrected to diff_2
                begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a == b selection failed");
                end
            end
        end
    endtask

    // Function to extract exponent from a 64-bit floating-point number
    function [10:0] extract_exponent(input [63:0] value);
        begin
            extract_exponent = value[62:52]; // IEEE 754 exponent bits
        end
    endfunction

    // Function to extract mantissa from a 64-bit floating-point number
    function [51:0] extract_mantissa(input [63:0] value);
        begin
            extract_mantissa = value[51:0]; // IEEE 754 mantissa bits
        end
    endfunction

endmodule
