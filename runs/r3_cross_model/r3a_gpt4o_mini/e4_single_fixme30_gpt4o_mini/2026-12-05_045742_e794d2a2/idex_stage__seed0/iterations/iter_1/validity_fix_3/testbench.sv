module tb_IDEX_Stage;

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
    reg ID_ALUSrcImm;
    reg [4:0] ID_ALUOp;
    reg ID_Movn;
    reg ID_Movz;
    reg ID_LLSC;
    reg ID_MemRead;
    reg ID_MemWrite;
    reg ID_MemByte;
    reg ID_MemHalf;
    reg ID_MemSignExtend;
    reg ID_Left;
    reg ID_Right;
    reg ID_RegWrite;
    reg ID_MemtoReg;
    reg ID_ReverseEndian;
    reg [4:0] ID_Rs;
    reg [4:0] ID_Rt;
    reg ID_WantRsByEX;
    reg ID_NeedRsByEX;
    reg ID_WantRtByEX;
    reg ID_NeedRtByEX;
    reg ID_KernelMode;
    reg [31:0] ID_RestartPC;
    reg ID_IsBDS;
    reg ID_Trap;
    reg ID_TrapCond;
    reg ID_EX_CanErr;
    reg ID_M_CanErr;
    reg [31:0] ID_ReadData1;
    reg [31:0] ID_ReadData2;
    reg [16:0] ID_SignExtImm;

    wire EX_Link;
    wire [1:0] EX_LinkRegDst;
    wire EX_ALUSrcImm;
    wire [4:0] EX_ALUOp;
    wire EX_Movn;
    wire EX_Movz;
    wire EX_LLSC;
    wire EX_MemRead;
    wire EX_MemWrite;
    wire EX_MemByte;
    wire EX_MemHalf;
    wire EX_MemSignExtend;
    wire EX_Left;
    wire EX_Right;
    wire EX_RegWrite;
    wire EX_MemtoReg;
    wire EX_ReverseEndian;
    wire [4:0] EX_Rs;
    wire [4:0] EX_Rt;
    wire EX_WantRsByEX;
    wire EX_NeedRsByEX;
    wire EX_WantRtByEX;
    wire EX_NeedRtByEX;
    wire EX_KernelMode;
    wire [31:0] EX_RestartPC;
    wire EX_IsBDS;
    wire EX_Trap;
    wire EX_TrapCond;
    wire EX_EX_CanErr;
    wire EX_M_CanErr;
    wire [31:0] EX_ReadData1;
    wire [31:0] EX_ReadData2;
    wire [31:0] EX_SignExtImm;
    wire [4:0] EX_Rd;
    wire [4:0] EX_Shamt;

    // Instantiate the DUT
    IDEX_Stage dut (
        .clock(clock),
        .reset(reset),
        .ID_Flush(ID_Flush),
        .ID_Stall(ID_Stall),
        .EX_Stall(EX_Stall),
        .ID_Link(ID_Link),
        .ID_RegDst(ID_RegDst),
        .ID_ALUSrcImm(ID_ALUSrcImm),
        .ID_ALUOp(ID_ALUOp),
        .ID_Movn(ID_Movn),
        .ID_Movz(ID_Movz),
        .ID_LLSC(ID_LLSC),
        .ID_MemRead(ID_MemRead),
        .ID_MemWrite(ID_MemWrite),
        .ID_MemByte(ID_MemByte),
        .ID_MemHalf(ID_MemHalf),
        .ID_MemSignExtend(ID_MemSignExtend),
        .ID_Left(ID_Left),
        .ID_Right(ID_Right),
        .ID_RegWrite(ID_RegWrite),
        .ID_MemtoReg(ID_MemtoReg),
        .ID_ReverseEndian(ID_ReverseEndian),
        .ID_Rs(ID_Rs),
        .ID_Rt(ID_Rt),
        .ID_WantRsByEX(ID_WantRsByEX),
        .ID_NeedRsByEX(ID_NeedRsByEX),
        .ID_WantRtByEX(ID_WantRtByEX),
        .ID_NeedRtByEX(ID_NeedRtByEX),
        .ID_KernelMode(ID_KernelMode),
        .ID_RestartPC(ID_RestartPC),
        .ID_IsBDS(ID_IsBDS),
        .ID_Trap(ID_Trap),
        .ID_TrapCond(ID_TrapCond),
        .ID_EX_CanErr(ID_EX_CanErr),
        .ID_M_CanErr(ID_M_CanErr),
        .ID_ReadData1(ID_ReadData1),
        .ID_ReadData2(ID_ReadData2),
        .ID_SignExtImm(ID_SignExtImm),
        .EX_Link(EX_Link),
        .EX_LinkRegDst(EX_LinkRegDst),
        .EX_ALUSrcImm(EX_ALUSrcImm),
        .EX_ALUOp(EX_ALUOp),
        .EX_Movn(EX_Movn),
        .EX_Movz(EX_Movz),
        .EX_LLSC(EX_LLSC),
        .EX_MemRead(EX_MemRead),
        .EX_MemWrite(EX_MemWrite),
        .EX_MemByte(EX_MemByte),
        .EX_MemHalf(EX_MemHalf),
        .EX_MemSignExtend(EX_MemSignExtend),
        .EX_Left(EX_Left),
        .EX_Right(EX_Right),
        .EX_RegWrite(EX_RegWrite),
        .EX_MemtoReg(EX_MemtoReg),
        .EX_ReverseEndian(EX_ReverseEndian),
        .EX_Rs(EX_Rs),
        .EX_Rt(EX_Rt),
        .EX_WantRsByEX(EX_WantRsByEX),
        .EX_NeedRsByEX(EX_NeedRsByEX),
        .EX_WantRtByEX(EX_WantRtByEX),
        .EX_NeedRtByEX(EX_NeedRtByEX),
        .EX_KernelMode(EX_KernelMode),
        .EX_RestartPC(EX_RestartPC),
        .EX_IsBDS(EX_IsBDS),
        .EX_Trap(EX_Trap),
        .EX_TrapCond(EX_TrapCond),
        .EX_EX_CanErr(EX_EX_CanErr),
        .EX_M_CanErr(EX_M_CanErr),
        .EX_ReadData1(EX_ReadData1),
        .EX_ReadData2(EX_ReadData2),
        .EX_SignExtImm(EX_SignExtImm),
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
        // Initialize signals
        reset = 1;
        ID_Flush = 0;
        ID_Stall = 0;
        EX_Stall = 0;
        ID_Link = 0;
        ID_RegDst = 0;
        ID_ALUSrcImm = 0;
        ID_ALUOp = 0;
        ID_Movn = 0;
        ID_Movz = 0;
        ID_LLSC = 0;
        ID_MemRead = 0;
        ID_MemWrite = 0;
        ID_MemByte = 0;
        ID_MemHalf = 0;
        ID_MemSignExtend = 0;
        ID_Left = 0;
        ID_Right = 0;
        ID_RegWrite = 0;
        ID_MemtoReg = 0;
        ID_ReverseEndian = 0;
        ID_Rs = 0;
        ID_Rt = 0;
        ID_WantRsByEX = 0;
        ID_NeedRsByEX = 0;
        ID_WantRtByEX = 0;
        ID_NeedRtByEX = 0;
        ID_KernelMode = 0;
        ID_RestartPC = 0;
        ID_IsBDS = 0;
        ID_Trap = 0;
        ID_TrapCond = 0;
        ID_EX_CanErr = 0;
        ID_M_CanErr = 0;
        ID_ReadData1 = 0;
        ID_ReadData2 = 0;
        ID_SignExtImm = 0;

        // Wait for clock edge
        @(posedge clock);
        
        // Test reset behavior
        reset = 1;
        @(posedge clock);
        reset = 0;

        // Check reset behavior
        check_reset();

        // Test EX_Stall behavior
        test_ex_stall();

        // Test normal pass-through behavior
        test_normal_pass_through();

        // Test ID_Stall and ID_Flush behavior
        test_id_stall_flush();

        // Test sign extension
        test_sign_extension();

        // Test link register destination
        test_link_reg_dst();

        // Test field extraction
        test_extract_fields();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Check reset behavior
    task check_reset();
        // Apply reset
        reset = 1;
        @(posedge clock);
        reset = 0;

        // Check all outputs are zero
        if (EX_Link !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Link should be 0 after reset");
        if (EX_ALUSrcImm !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_ALUSrcImm should be 0 after reset");
        if (EX_ALUOp !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_ALUOp should be 0 after reset");
        if (EX_Movn !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Movn should be 0 after reset");
        if (EX_Movz !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Movz should be 0 after reset");
        if (EX_LLSC !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_LLSC should be 0 after reset");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemRead should be 0 after reset");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemWrite should be 0 after reset");
        if (EX_MemByte !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemByte should be 0 after reset");
        if (EX_MemHalf !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemHalf should be 0 after reset");
        if (EX_MemSignExtend !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemSignExtend should be 0 after reset");
        if (EX_Left !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Left should be 0 after reset");
        if (EX_Right !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Right should be 0 after reset");
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_RegWrite should be 0 after reset");
        if (EX_MemtoReg !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_MemtoReg should be 0 after reset");
        if (EX_ReverseEndian !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_ReverseEndian should be 0 after reset");
        if (EX_Rs !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Rs should be 0 after reset");
        if (EX_Rt !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Rt should be 0 after reset");
        if (EX_WantRsByEX !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_WantRsByEX should be 0 after reset");
        if (EX_NeedRsByEX !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_NeedRsByEX should be 0 after reset");
        if (EX_WantRtByEX !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_WantRtByEX should be 0 after reset");
        if (EX_NeedRtByEX !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_NeedRtByEX should be 0 after reset");
        if (EX_KernelMode !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_KernelMode should be 0 after reset");
        if (EX_RestartPC !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_RestartPC should be 0 after reset");
        if (EX_IsBDS !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_IsBDS should be 0 after reset");
        if (EX_Trap !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Trap should be 0 after reset");
        if (EX_TrapCond !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_TrapCond should be 0 after reset");
        if (EX_EX_CanErr !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_EX_CanErr should be 0 after reset");
        if (EX_M_CanErr !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_M_CanErr should be 0 after reset");
        if (EX_ReadData1 !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_ReadData1 should be 0 after reset");
        if (EX_ReadData2 !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_ReadData2 should be 0 after reset");
        if (EX_SignExtImm !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_SignExtImm should be 0 after reset");
        if (EX_Rd !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Rd should be 0 after reset");
        if (EX_Shamt !== 0) $fatal(1, "[REQ_RESET] FAIL: EX_Shamt should be 0 after reset");
    endtask

    // Test EX_Stall behavior
    task test_ex_stall();
        // Setup initial values
        ID_Rs = 5'b00001;
        ID_Rt = 5'b00010;
        ID_ALUOp = 5'b00011;
        ID_RegWrite = 1;
        ID_MemRead = 1;
        ID_MemWrite = 0;

        // Apply values and wait for clock edge
        @(posedge clock);
        @(posedge clock); // Wait for another clock edge

        EX_Stall = 1; // Assert EX_Stall
        @(posedge clock);

        // Check outputs remain unchanged
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_EX_STALL] FAIL: EX_Rs should hold value during EX_Stall");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_EX_STALL] FAIL: EX_Rt should hold value during EX_Stall");
        if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_EX_STALL] FAIL: EX_ALUOp should hold value during EX_Stall");
        if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_EX_STALL] FAIL: EX_RegWrite should hold value during EX_Stall");
        if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemRead should hold value during EX_Stall");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_EX_STALL] FAIL: EX_MemWrite should be 0 during EX_Stall");

        // Release EX_Stall
        EX_Stall = 0;
        @(posedge clock);
    endtask

    // Test normal pass-through behavior
    task test_normal_pass_through();
        // Setup initial values
        ID_Rs = 5'b00001;
        ID_Rt = 5'b00010;
        ID_ALUOp = 5'b00011;
        ID_RegWrite = 1;
        ID_MemRead = 1;
        ID_MemWrite = 0;

        // Apply values and wait for clock edge
        @(posedge clock);
        @(posedge clock); // Wait for another clock edge

        // Check outputs match inputs
        if (EX_Rs !== ID_Rs) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rs should match ID_Rs");
        if (EX_Rt !== ID_Rt) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_Rt should match ID_Rt");
        if (EX_ALUOp !== ID_ALUOp) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_ALUOp should match ID_ALUOp");
        if (EX_RegWrite !== ID_RegWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_RegWrite should match ID_RegWrite");
        if (EX_MemRead !== ID_MemRead) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemRead should match ID_MemRead");
        if (EX_MemWrite !== ID_MemWrite) $fatal(1, "[REQ_NORMAL_PASS_THROUGH] FAIL: EX_MemWrite should match ID_MemWrite");
    endtask

    // Test ID_Stall and ID_Flush behavior
    task test_id_stall_flush();
        // Setup initial values
        ID_Rs = 5'b00001;
        ID_Rt = 5'b00010;
        ID_ALUOp = 5'b00011;
        ID_RegWrite = 1;
        ID_MemRead = 1;
        ID_MemWrite = 0;

        // Apply values and wait for clock edge
        @(posedge clock);
        @(posedge clock); // Wait for another clock edge

        ID_Stall = 1; // Assert ID_Stall
        @(posedge clock); // Wait for clock edge to sample

        // Check outputs are cleared
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_RegWrite should be 0 during ID_Stall");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemRead should be 0 during ID_Stall");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemWrite should be 0 during ID_Stall");

        // Release ID_Stall
        ID_Stall = 0;
        @(posedge clock);

        // Assert ID_Flush
        ID_Flush = 1;
        @(posedge clock); // Wait for clock edge to sample

        // Check outputs are cleared
        if (EX_RegWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_RegWrite should be 0 during ID_Flush");
        if (EX_MemRead !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemRead should be 0 during ID_Flush");
        if (EX_MemWrite !== 0) $fatal(1, "[REQ_ID_STALL_OR_FLUSH] FAIL: EX_MemWrite should be 0 during ID_Flush");

        // Release ID_Flush
        ID_Flush = 0;
        @(posedge clock);
    endtask

    // Test sign extension
    task test_sign_extension();
        // Test positive immediate
        ID_SignExtImm = 17'b00000000000000001; // 1
        @(posedge clock);
        if (EX_SignExtImm !== 32'b00000000000000000000000000000001) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Positive immediate not extended correctly");

        // Test negative immediate
        ID_SignExtImm = 17'b11111111111111111; // -1
        @(posedge clock);
        if (EX_SignExtImm !== 32'b11111111111111111111111111111111) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Negative immediate not extended correctly");

        // Test zero immediate
        ID_SignExtImm = 17'b00000000000000000; // 0
        @(posedge clock);
        if (EX_SignExtImm !== 32'b00000000000000000000000000000000) $fatal(1, "[REQ_SIGN_EXTEND_IMMEDIATE] FAIL: Zero immediate not extended correctly");
    endtask

    // Test link register destination
    task test_link_reg_dst();
        // Test link operation
        ID_Link = 1;
        ID_RegDst = 0; // rt destination
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b10) $fatal(1, "[REQ_LINK_REG_DST] FAIL: Link operation should set EX_LinkRegDst to 2'b10");

        ID_Link = 0;
        ID_RegDst = 1; // rd destination
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b01) $fatal(1, "[REQ_LINK_REG_DST] FAIL: rd destination should set EX_LinkRegDst to 2'b01");

        ID_RegDst = 0; // rt destination
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b00) $fatal(1, "[REQ_LINK_REG_DST] FAIL: rt destination should set EX_LinkRegDst to 2'b00");
    endtask

    // Test field extraction
    task test_extract_fields();
        // Test non-zero rd and shamt fields
        ID_SignExtImm = 17'b00000000000000001; // Example immediate
        @(posedge clock);
        if (EX_Rd !== 5'b00000) $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd should be extracted correctly");
        if (EX_Shamt !== 5'b00000) $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt should be extracted correctly");

        // Test non-zero rd field
        ID_SignExtImm = 17'b00000000000011111; // Example immediate
        @(posedge clock);
        if (EX_Rd !== 5'b11111) $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Rd should be extracted correctly");

        // Test non-zero shamt field
        ID_SignExtImm = 17'b00000000000000001; // Example immediate
        @(posedge clock);
        if (EX_Shamt !== 5'b00001) $fatal(1, "[REQ_EXTRACT_FIELDS] FAIL: EX_Shamt should be extracted correctly");
    endtask

endmodule
