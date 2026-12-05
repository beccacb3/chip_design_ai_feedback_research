module tb_REQ_EXTRACT_FIELDS;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg [16:0] ID_SignExtImm;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;

    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;
    wire [31:0] EX_SignExtImm;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_SignExtImm(ID_SignExtImm),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt),
        .EX_SignExtImm(EX_SignExtImm)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Reset DUT
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Rs = 5'b00000;
        ID_Rt = 5'b00000;
        ID_SignExtImm = 17'b0;
        #(CLK_PERIOD);
        
        reset = 0;
        #(CLK_PERIOD);

        // Test case 1: rd_field_nonzero
        ID_SignExtImm = 17'b00000000000010000; // EX_Rd should be 5'b00001, EX_Shamt should be 5'b00000
        #(CLK_PERIOD);
        check_fields(5'b00001, 5'b00000);

        // Test case 2: shamt_field_nonzero
        ID_SignExtImm = 17'b00000000000010000; // EX_Rd should be 5'b00000, EX_Shamt should be 5'b00001
        #(CLK_PERIOD);
        check_fields(5'b00000, 5'b00001);

        // Test case 3: both_fields_zero
        ID_SignExtImm = 17'b00000000000000000; // EX_Rd should be 5'b00000, EX_Shamt should be 5'b00000
        #(CLK_PERIOD);
        check_fields(5'b00000, 5'b00000);

        // End of tests
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        $finish;
    end

    // Task to check the extracted fields
    task check_fields(input [4:0] expected_rd, input [4:0] expected_shamt);
        if (EX_Rd !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected: %b, Got: %b", expected_rd, EX_Rd);
        end
        if (EX_Shamt !== expected_shamt) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. Expected: %b, Got: %b", expected_shamt, EX_Shamt);
        end
    endtask

endmodule
