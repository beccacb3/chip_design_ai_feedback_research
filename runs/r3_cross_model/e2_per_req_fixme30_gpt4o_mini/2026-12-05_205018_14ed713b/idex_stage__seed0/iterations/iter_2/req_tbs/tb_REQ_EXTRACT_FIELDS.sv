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
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Rd(EX_Rd),
        .EX_Shamt(EX_Shamt)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        #CLK_PERIOD;
        
        reset = 0; // Release reset
        #CLK_PERIOD;

        // Test case 1: rd_field_nonzero
        ID_SignExtImm = 17'b00000000000100000; // EX_Rd should be 5'b00001, EX_Shamt should be 5'b00000
        #CLK_PERIOD;
        check_fields(5'b00001, 5'b00000);

        // Test case 2: shamt_field_nonzero
        ID_SignExtImm = 17'b00000000000010001; // EX_Rd should be 5'b00000, EX_Shamt should be 5'b00001
        #CLK_PERIOD;
        check_fields(5'b00000, 5'b00001);

        // Test case 3: both_fields_zero
        ID_SignExtImm = 17'b00000000000000000; // EX_Rd should be 5'b00000, EX_Shamt should be 5'b00000
        #CLK_PERIOD;
        check_fields(5'b00000, 5'b00000);

        // End of tests
        $display("PASS: [REQ_EXTRACT_FIELDS]");
        $finish;
    end

    // Task to check extracted fields
    task check_fields(input [4:0] expected_rd, input [4:0] expected_shamt);
        if (EX_Rd !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Rd mismatch. Expected: %b, Got: %b", expected_rd, EX_Rd);
        end
        if (EX_Shamt !== expected_shamt) begin
            $fatal(1, "FAIL: [REQ_EXTRACT_FIELDS] EX_Shamt mismatch. Expected: %b, Got: %b", expected_shamt, EX_Shamt);
        end
    endtask

endmodule
