module tb_REQ_LINK_REG_DST;

    // DUT signals
    logic        clock;
    logic        reset;
    logic        ID_Flush;
    logic        ID_Stall;
    logic        EX_Stall;
    logic        ID_Link;
    logic        ID_RegDst;
    logic        ID_ALUSrcImm;
    logic [4:0]  ID_ALUOp;
    logic        ID_Movn;
    logic        ID_Movz;
    logic        ID_LLSC;
    logic        ID_MemRead;
    logic        ID_MemWrite;
    logic        ID_MemByte;
    logic        ID_MemHalf;
    logic        ID_MemSignExtend;
    logic        ID_Left;
    logic        ID_Right;
    logic        ID_RegWrite;
    logic        ID_MemtoReg;
    logic        ID_ReverseEndian;
    logic [4:0]  ID_Rs;
    logic [4:0]  ID_Rt;
    logic        ID_WantRsByEX;
    logic        ID_NeedRsByEX;
    logic        ID_WantRtByEX;
    logic        ID_NeedRtByEX;
    logic        ID_KernelMode;
    logic [31:0] ID_RestartPC;
    logic        ID_IsBDS;
    logic        ID_Trap;
    logic        ID_TrapCond;
    logic        ID_EX_CanErr;
    logic        ID_M_CanErr;
    logic [31:0] ID_ReadData1;
    logic [31:0] ID_ReadData2;
    logic [16:0] ID_SignExtImm;

    wire        EX_Link;
    wire [1:0]  EX_LinkRegDst;
    wire        EX_ALUSrcImm;
    wire [4:0]  EX_ALUOp;
    wire        EX_Movn;
    wire        EX_Movz;
    wire        EX_LLSC;
    wire        EX_MemRead;
    wire        EX_MemWrite;
    wire        EX_MemByte;
    wire        EX_MemHalf;
    wire        EX_MemSignExtend;
    wire        EX_Left;
    wire        EX_Right;
    wire        EX_RegWrite;
    wire        EX_MemtoReg;
    wire        EX_ReverseEndian;
    wire [4:0]  EX_Rs;
    wire [4:0]  EX_Rt;
    wire        EX_WantRsByEX;
    wire        EX_NeedRsByEX;
    wire        EX_WantRtByEX;
    wire        EX_NeedRtByEX;
    wire        EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire        EX_IsBDS;
    wire        EX_Trap;
    wire        EX_TrapCond;
    wire        EX_EX_CanErr;
    wire        EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0]  EX_Rd;
    wire [4:0]  EX_Shamt;

    // Instantiate DUT
    IDEX_Stage dut (
        .clock           (clock),
        .reset           (reset),
        .ID_Flush        (ID_Flush),
        .ID_Stall        (ID_Stall),
        .EX_Stall        (EX_Stall),
        .ID_Link         (ID_Link),
        .ID_RegDst       (ID_RegDst),
        .ID_ALUSrcImm    (ID_ALUSrcImm),
        .ID_ALUOp        (ID_ALUOp),
        .ID_Movn         (ID_Movn),
        .ID_Movz         (ID_Movz),
        .ID_LLSC         (ID_LLSC),
        .ID_MemRead      (ID_MemRead),
        .ID_MemWrite     (ID_MemWrite),
        .ID_MemByte      (ID_MemByte),
        .ID_MemHalf      (ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left         (ID_Left),
        .ID_Right        (ID_Right),
        .ID_RegWrite     (ID_RegWrite),
        .ID_MemtoReg     (ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs           (ID_Rs),
        .ID_Rt           (ID_Rt),
        .ID_WantRsByEX   (ID_WantRsByEX),
        .ID_NeedRsByEX   (ID_NeedRsByEX),
        .ID_WantRtByEX   (ID_WantRtByEX),
        .ID_NeedRtByEX   (ID_NeedRtByEX),
        .ID_KernelMode   (ID_KernelMode),
        .ID_RestartPC    (ID_RestartPC),
        .ID_IsBDS        (ID_IsBDS),
        .ID_Trap         (ID_Trap),
        .ID_TrapCond     (ID_TrapCond),
        .ID_EX_CanErr    (ID_EX_CanErr),
        .ID_M_CanErr     (ID_M_CanErr),
        .ID_ReadData1    (ID_ReadData1),
        .ID_ReadData2    (ID_ReadData2),
        .ID_SignExtImm   (ID_SignExtImm),
        .EX_Link         (EX_Link),
        .EX_LinkRegDst   (EX_LinkRegDst),
        .EX_ALUSrcImm    (EX_ALUSrcImm),
        .EX_ALUOp        (EX_ALUOp),
        .EX_Movn         (EX_Movn),
        .EX_Movz         (EX_Movz),
        .EX_LLSC         (EX_LLSC),
        .EX_MemRead      (EX_MemRead),
        .EX_MemWrite     (EX_MemWrite),
        .EX_MemByte      (EX_MemByte),
        .EX_MemHalf      (EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left         (EX_Left),
        .EX_Right        (EX_Right),
        .EX_RegWrite     (EX_RegWrite),
        .EX_MemtoReg     (EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs           (EX_Rs),
        .EX_Rt           (EX_Rt),
        .EX_WantRsByEX   (EX_WantRsByEX),
        .EX_NeedRsByEX   (EX_NeedRsByEX),
        .EX_WantRtByEX   (EX_WantRtByEX),
        .EX_NeedRtByEX   (EX_NeedRtByEX),
        .EX_KernelMode   (EX_KernelMode),
        .EX_RestartPC    (EX_RestartPC),
        .EX_IsBDS        (EX_IsBDS),
        .EX_Trap         (EX_Trap),
        .EX_TrapCond     (EX_TrapCond),
        .EX_EX_CanErr    (EX_EX_CanErr),
        .EX_M_CanErr     (EX_M_CanErr),
        .EX_ReadData1    (EX_ReadData1),
        .EX_ReadData2    (EX_ReadData2),
        .EX_SignExtImm   (EX_SignExtImm),
        .EX_Rd           (EX_Rd),
        .EX_Shamt        (EX_Shamt)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Task to initialize all inputs to default values
    task automatic init_inputs();
        ID_Flush         = 1'b0;
        ID_Stall         = 1'b0;
        EX_Stall         = 1'b0;
        ID_Link          = 1'b0;
        ID_RegDst        = 1'b0;
        ID_ALUSrcImm     = 1'b0;
        ID_ALUOp         = 5'b0;
        ID_Movn          = 1'b0;
        ID_Movz          = 1'b0;
        ID_LLSC          = 1'b0;
        ID_MemRead       = 1'b0;
        ID_MemWrite      = 1'b0;
        ID_MemByte       = 1'b0;
        ID_MemHalf       = 1'b0;
        ID_MemSignExtend = 1'b0;
        ID_Left          = 1'b0;
        ID_Right         = 1'b0;
        ID_RegWrite      = 1'b0;
        ID_MemtoReg      = 1'b0;
        ID_ReverseEndian = 1'b0;
        ID_Rs            = 5'b0;
        ID_Rt            = 5'b0;
        ID_WantRsByEX    = 1'b0;
        ID_NeedRsByEX    = 1'b0;
        ID_WantRtByEX    = 1'b0;
        ID_NeedRtByEX    = 1'b0;
        ID_KernelMode    = 1'b0;
        ID_RestartPC     = 32'b0;
        ID_IsBDS         = 1'b0;
        ID_Trap          = 1'b0;
        ID_TrapCond      = 1'b0;
        ID_EX_CanErr     = 1'b0;
        ID_M_CanErr      = 1'b0;
        ID_ReadData1     = 32'b0;
        ID_ReadData2     = 32'b0;
        ID_SignExtImm    = 17'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge clock);
        // Drive inputs to known state while reset is active
        init_inputs();
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
    endtask

    // Task to drive inputs and wait one clock cycle
    task automatic drive_and_cycle();
        @(posedge clock);
    endtask

    // Task to check EX_LinkRegDst against expected value
    task automatic check_linkregdst(input [1:0] expected);
        // EX_LinkRegDst is combinational from EX_Link and EX_RegDst.
        // EX_Link and EX_RegDst are registered outputs that update
        // on the clock edge from ID_Link and ID_RegDst.
        // Therefore, we must check after a clock edge has propagated
        // the ID inputs to the EX pipeline registers.
        if (EX_LinkRegDst !== expected) begin
            $fatal(1, "FAIL: [REQ_LINK_REG_DST] EX_LinkRegDst = %b, expected %b (ID_Link=%b, ID_RegDst=%b, EX_Link=%b)",
                   EX_LinkRegDst, expected, ID_Link, ID_RegDst, EX_Link);
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        init_inputs();
        apply_reset();

        // After reset, EX_Link and EX_RegDst should be 0, so EX_LinkRegDst = 2'b00
        check_linkregdst(2'b00);

        // ------------------------------------------------------------
        // Scenario: link_operation (EX_Link=1, EX_RegDst=X)
        // Expected: EX_LinkRegDst = 2'b10
        // Specification: EX_LinkRegDst is 2'b10 for link operations,
        // regardless of EX_RegDst value.
        // ------------------------------------------------------------
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b10);

        // Try with RegDst=1 — link still dominates
        ID_Link   = 1'b1;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        check_linkregdst(2'b10);

        // ------------------------------------------------------------
        // Scenario: rd_destination (EX_Link=0, EX_RegDst=1)
        // Expected: EX_LinkRegDst = 2'b01
        // ------------------------------------------------------------
        ID_Link   = 1'b0;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        check_linkregdst(2'b01);

        // ------------------------------------------------------------
        // Scenario: rt_destination (EX_Link=0, EX_RegDst=0)
        // Expected: EX_LinkRegDst = 2'b00
        // ------------------------------------------------------------
        ID_Link   = 1'b0;
        ID_RegDst = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b00);

        // ------------------------------------------------------------
        // Verify that EX_Stall does not affect EX_LinkRegDst
        // EX_LinkRegDst is combinational from EX_Link/EX_RegDst.
        // When EX_Stall=1, the pipeline registers hold their value,
        // so EX_LinkRegDst should remain unchanged from previous cycle.
        // ------------------------------------------------------------
        // First set up a known state: link operation
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        EX_Stall  = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b10);

        // Now assert EX_Stall and change ID inputs — EX outputs should hold
        EX_Stall  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        // EX_Link should still be 1 (stalled), so EX_LinkRegDst = 2'b10
        check_linkregdst(2'b10);

        // Release stall and let new values propagate
        EX_Stall  = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b01);

        // ------------------------------------------------------------
        // Verify that ID_Stall does not affect EX_LinkRegDst
        // When ID_Stall=1, ID stage outputs are held, so EX stage
        // should continue to see the previous valid values.
        // ------------------------------------------------------------
        ID_Link   = 1'b1;
        ID_RegDst = 1'b0;
        ID_Stall  = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b10);

        // Assert ID_Stall and change ID inputs — previous values should persist
        ID_Stall  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        // ID_Stall prevents new ID values from entering EX,
        // so EX_LinkRegDst should remain 2'b10
        check_linkregdst(2'b10);

        // Release stall
        ID_Stall  = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b01);

        // ------------------------------------------------------------
        // Verify that ID_Flush zeros out EX_Link and EX_RegDst,
        // causing EX_LinkRegDst to become 2'b00
        // ------------------------------------------------------------
        // First set up a non-zero state
        ID_Link   = 1'b1;
        ID_RegDst = 1'b1;
        ID_Flush  = 1'b0;
        drive_and_cycle();
        check_linkregdst(2'b10);

        // Now assert ID_Flush — next cycle EX should be cleared
        ID_Flush  = 1'b1;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b0;
        drive_and_cycle();
        // After flush, EX_Link=0, EX_RegDst=0 => EX_LinkRegDst=2'b00
        check_linkregdst(2'b00);

        // Verify that after deasserting flush, normal operation resumes
        ID_Flush  = 1'b0;
        ID_Link   = 1'b0;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        check_linkregdst(2'b01);

        // ------------------------------------------------------------
        // Corner case: Reset during operation
        // ------------------------------------------------------------
        ID_Link   = 1'b1;
        ID_RegDst = 1'b1;
        drive_and_cycle();
        check_linkregdst(2'b10);

        apply_reset();
        check_linkregdst(2'b00);

        $display("PASS: [REQ_LINK_REG_DST]");
        $finish;
    end

endmodule
