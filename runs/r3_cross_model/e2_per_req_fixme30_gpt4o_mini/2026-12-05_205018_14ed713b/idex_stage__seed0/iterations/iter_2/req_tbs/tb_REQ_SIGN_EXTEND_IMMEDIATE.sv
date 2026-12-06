module tb_REQ_SIGN_EXTEND_IMMEDIATE;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clock;
    reg reset;
    reg [16:0] ID_SignExtImm;
    wire [31:0] EX_SignExtImm;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_SignExtImm(EX_SignExtImm)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        ID_SignExtImm = 17'b0;

        // Apply reset
        @(posedge clock);
        reset = 0;

        // Allow time for DUT to initialize
        @(posedge clock);
        @(posedge clock);

        // Test cases
        test_sign_extension(17'b00000000000000000, 32'b00000000000000000000000000000000); // zero_immediate
        test_sign_extension(17'b01111111111111111, 32'b00000000000000000000000001111111); // positive_immediate
        test_sign_extension(17'b10000000000000000, 32'b11111111111111111111111110000000); // negative_immediate

        // End simulation
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end

    // Task to test sign extension
    task test_sign_extension(input logic [16:0] immediate, input logic [31:0] expected);
        begin
            // Set the immediate value
            ID_SignExtImm = immediate;

            // Wait for the next clock edge
            @(posedge clock);

            // Check the output
            if (EX_SignExtImm !== expected) begin
                $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Expected %h, got %h", expected, EX_SignExtImm);
            end
        end
    endtask

endmodule
