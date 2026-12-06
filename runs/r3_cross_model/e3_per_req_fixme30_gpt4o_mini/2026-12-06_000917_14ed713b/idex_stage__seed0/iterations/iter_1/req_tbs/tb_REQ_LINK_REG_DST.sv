module tb_REQ_LINK_REG_DST;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clock;
    reg reset;
    reg ID_Flush;
    reg ID_Stall;
    reg EX_Stall;
    reg ID_Link;
    reg ID_RegDst;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg [16:0] ID_SignExtImm;
    
    wire [1:0] EX_LinkRegDst;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_LinkRegDst(EX_LinkRegDst)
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
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_Rs = 5'b00000;
        ID_Rt = 5'b00000;
        ID_SignExtImm = 17'b0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case 1: Link operation
        ID_Link = 1;
        ID_RegDst = 0; // rt destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b10) 
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b10 for link operation");

        // Test case 2: rd destination
        ID_Link = 0;
        ID_RegDst = 1; // rd destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b01) 
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b01 for rd destination");

        // Test case 3: rt destination
        ID_RegDst = 0; // rt destination
        #(CLK_PERIOD);
        if (EX_LinkRegDst !== 2'b00) 
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] Expected EX_LinkRegDst to be 2'b00 for rt destination");

        // End of tests
        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end

endmodule
