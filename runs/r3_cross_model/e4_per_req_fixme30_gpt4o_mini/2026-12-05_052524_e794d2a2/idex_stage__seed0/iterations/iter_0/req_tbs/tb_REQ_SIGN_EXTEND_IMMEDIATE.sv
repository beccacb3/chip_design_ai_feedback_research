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
        #(CLK_PERIOD);
        
        // Release reset
        reset = 0;
        #(CLK_PERIOD);

        // Test positive immediate
        ID_SignExtImm = 17'b00000000000000001; // 1
        #(CLK_PERIOD);
        check_sign_extension(32'h00000001);

        // Test negative immediate
        ID_SignExtImm = 17'b11111111111111111; // -1
        #(CLK_PERIOD);
        check_sign_extension(32'hFFFFFFFF);

        // Test zero immediate
        ID_SignExtImm = 17'b00000000000000000; // 0
        #(CLK_PERIOD);
        check_sign_extension(32'h00000000);

        // End simulation
        $display("PASS: [REQ_SIGN_EXTEND_IMMEDIATE]");
        $finish;
    end

    // Task to check sign extension
    task check_sign_extension(input logic [31:0] expected_value);
        if (EX_SignExtImm !== expected_value) begin
            $fatal(1, "FAIL: [REQ_SIGN_EXTEND_IMMEDIATE] Expected %h, got %h", expected_value, EX_SignExtImm);
        end
    endtask

endmodule
