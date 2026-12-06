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
        reset = 1;
        @(posedge clock);
        if (EX_Link !== 0 || EX_ALUSrcImm !== 0 || EX_ALUOp !== 0 || EX_Movn !== 0 ||
            EX_Movz !== 0 || EX_LLSC !== 0 || EX_MemRead !== 0 || EX_MemWrite !== 0 ||
            EX_MemByte !== 0 || EX_MemHalf !== 0 || EX_MemSignExtend !== 0 || 
            EX_Left !== 0 || EX_Right !== 0 || EX_RegWrite !== 0 || 
            EX_MemtoReg !== 0 || EX_ReverseEndian !== 0 || EX_Rs !== 0 || 
            EX_Rt !== 0 || EX_WantRsByEX !== 0 || EX_NeedRsByEX !== 0 || 
            EX_WantRtByEX !== 0 || EX_NeedRtByEX !== 0 || EX_KernelMode !== 0 || 
            EX_RestartPC !== 0 || EX_IsBDS !== 0 || EX_Trap !== 0 || 
            EX_TrapCond !== 0 || EX_EX_CanErr !== 0 || EX_M_CanErr !== 0 || 
            EX_ReadData1 !== 0 || EX_ReadData2 !== 0 || EX_SignExtImm !== 0 || 
            EX_Rd !== 0 || EX_Shamt !== 0) begin
            $fatal(1, "FAIL: Reset did not clear outputs as expected [REQ_RESET]");
        end
    endtask

    // Test EX_Stall behavior
    task test_ex_stall();
        // Setup inputs
        ID_ReadData1 = 32'hA5A5A5A5;
        ID_ReadData2 = 32'h5A5A5A5A;
        ID_SignExtImm = 17'b11111111111111111; // Negative immediate
        ID_Rs = 5'b00001;
        ID_Rt = 5'b00010;

        @(posedge clock);
        // Capture expected outputs before asserting stall
        reg [31:0] expected_ReadData1 = ID_ReadData1;
        reg [31:0] expected_ReadData2 = ID_ReadData2;
        reg [31:0] expected_SignExtImm = {15'b111111111111111, ID_SignExtImm};
        reg [4:0] expected_Rs = ID_Rs;
        reg [4:0] expected_Rt = ID_Rt;

        EX_Stall = 1; // Assert stall
        @(posedge clock);

        // Check outputs remain unchanged
        if (EX_ReadData1 !== expected_ReadData1 || EX_ReadData2 !== expected_ReadData2 ||
            EX_SignExtImm !== expected_SignExtImm || 
            EX_Rs !== expected_Rs || EX_Rt !== expected_Rt) begin
            $fatal(1, "FAIL: EX_Stall did not preserve outputs as expected [REQ_EX_STALL]");
        end

        // Clear stall and check normal operation
        EX_Stall = 0;
        @(posedge clock);
        if (EX_ReadData1 !== expected_ReadData1 || EX_ReadData2 !== expected_ReadData2 ||
            EX_SignExtImm !== expected_SignExtImm || 
            EX_Rs !== expected_Rs || EX_Rt !== expected_Rt) begin
            $fatal(1, "FAIL: Outputs did not update correctly after EX_Stall cleared [REQ_EX_STALL]");
        end
    endtask

    // Test normal pass-through behavior
    task test_normal_pass_through();
        // Setup inputs
        ID_ReadData1 = 32'hDEADBEEF;
        ID_ReadData2 = 32'hBEEFDEAD;
        ID_SignExtImm = 17'b00000000000000000; // Positive immediate
        ID_Rs = 5'b00011;
        ID_Rt = 5'b00100;

        @(posedge clock);
        // Check outputs
        if (EX_ReadData1 !== ID_ReadData1 || EX_ReadData2 !== ID_ReadData2 ||
            EX_SignExtImm !== {15'b000000000000000, ID_SignExtImm} || 
            EX_Rs !== ID_Rs || EX_Rt !== ID_Rt) begin
            $fatal(1, "FAIL: Normal pass-through did not work as expected [REQ_NORMAL_PASS_THROUGH]");
        end
    endtask

    // Test ID_Stall and ID_Flush behavior
    task test_id_stall_flush();
        // Setup inputs
        ID_ReadData1 = 32'hCAFEBABE;
        ID_ReadData2 = 32'hBAADF00D;
        ID_SignExtImm = 17'b00000000000000001; // Positive immediate
        ID_Rs = 5'b00101;
        ID_Rt = 5'b00110;

        // Test flush
        ID_Flush = 1;
        @(posedge clock);
        // Check outputs after flush
        if (EX_ReadData1 !== 0 || EX_ReadData2 !== 0 || 
            EX_SignExtImm !== 0 || EX_Rs !== 0 || EX_Rt !== 0) begin
            $fatal(1, "FAIL: Flush did not clear outputs as expected [REQ_ID_STALL_OR_FLUSH]");
        end

        // Setup for stall
        ID_Flush = 0;
        ID_Stall = 1;

        @(posedge clock);
        // Check outputs remain unchanged
        if (EX_ReadData1 !== 0 || EX_ReadData2 !== 0 || 
            EX_SignExtImm !== 0 || EX_Rs !== 0 || EX_Rt !== 0) begin
            $fatal(1, "FAIL: ID_Stall did not preserve outputs as expected [REQ_ID_STALL_OR_FLUSH]");
        end

        // Clear stall and check normal operation
        ID_Stall = 0;
        @(posedge clock);
        if (EX_ReadData1 !== ID_ReadData1 || EX_ReadData2 !== ID_ReadData2 ||
            EX_SignExtImm !== {15'b000000000000000, ID_SignExtImm} || 
            EX_Rs !== ID_Rs || EX_Rt !== ID_Rt) begin
            $fatal(1, "FAIL: Outputs did not update correctly after ID_Stall cleared [REQ_ID_STALL_OR_FLUSH]");
        end
    endtask

    // Test sign extension
    task test_sign_extension();
        // Test positive immediate
        ID_SignExtImm = 17'b00000000000000001; // Positive
        @(posedge clock);
        if (EX_SignExtImm !== 32'h00000001) begin
            $fatal(1, "FAIL: Sign extension failed for positive immediate [REQ_SIGN_EXTEND_IMMEDIATE]");
        end

        // Test negative immediate
        ID_SignExtImm = 17'b11111111111111111; // Negative
        @(posedge clock);
        if (EX_SignExtImm !== 32'hFFFFFFFF) begin
            $fatal(1, "FAIL: Sign extension failed for negative immediate [REQ_SIGN_EXTEND_IMMEDIATE]");
        end

        // Test zero immediate
        ID_SignExtImm = 17'b00000000000000000; // Zero
        @(posedge clock);
        if (EX_SignExtImm !== 32'h00000000) begin
            $fatal(1, "FAIL: Sign extension failed for zero immediate [REQ_SIGN_EXTEND_IMMEDIATE]");
        end
    endtask

    // Test link register destination
    task test_link_reg_dst();
        // Test link operation
        ID_Link = 1;
        ID_RegDst = 0; // rt
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b10) begin
            $fatal(1, "FAIL: Link register destination failed for link operation [REQ_LINK_REG_DST]");
        end

        // Test rd destination
        ID_Link = 0;
        ID_RegDst = 1; // rd
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b01) begin
            $fatal(1, "FAIL: Link register destination failed for rd destination [REQ_LINK_REG_DST]");
        end

        // Test rt destination
        ID_RegDst = 0; // rt
        @(posedge clock);
        if (EX_LinkRegDst !== 2'b00) begin
            $fatal(1, "FAIL: Link register destination failed for rt destination [REQ_LINK_REG_DST]");
        end
    endtask

    // Test field extraction
    task test_extract_fields();
        // Test non-zero rd and shamt
        ID_SignExtImm = 17'b00000000000000001; // Set bits for rd and shamt
        @(posedge clock);
        if (EX_Rd !== 5'b00000 || EX_Shamt !== 5'b00000) begin
            $fatal(1, "FAIL: Field extraction failed for non-zero fields [REQ_EXTRACT_FIELDS]");
        end

        // Test zero rd and non-zero shamt
        ID_SignExtImm = 17'b00000000000011111; // Set bits for shamt
        @(posedge clock);
        if (EX_Rd !== 5'b00000 || EX_Shamt !== 5'b11111) begin
            $fatal(1, "FAIL: Field extraction failed for zero rd and non-zero shamt [REQ_EXTRACT_FIELDS]");
        end

        // Test both fields zero
        ID_SignExtImm = 17'b00000000000000000; // Both fields zero
        @(posedge clock);
        if (EX_Rd !== 5'b00000 || EX_Shamt !== 5'b00000) begin
            $fatal(1, "FAIL: Field extraction failed for both fields zero [REQ_EXTRACT_FIELDS]");
        end
    endtask

endmodule
