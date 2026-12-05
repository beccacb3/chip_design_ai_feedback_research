`timescale 1ns/1ps

module tb_REQ_ID_STALL_OR_FLUSH;
    // DUT signals
    reg clock = 0;
    reg reset = 0;
    reg ID_Flush = 0;
    reg ID_Stall = 0;
    reg EX_Stall = 0;
    reg ID_Link = 0;
    reg ID_RegDst = 0;
    reg ID_ALUSrcImm = 0;
    reg [4:0] ID_ALUOp = 0;
    reg ID_Movn = 0;
    reg ID_Movz = 0;
    reg ID_LLSC = 0;
    reg ID_MemRead = 0;
    reg ID_MemWrite = 0;
    reg ID_MemByte = 0;
    reg ID_MemHalf = 0;
    reg ID_MemSignExtend = 0;
    reg ID_Left = 0;
    reg ID_Right = 0;
    reg ID_RegWrite = 0;
    reg ID_MemtoReg = 0;
    reg ID_ReverseEndian = 0;
    reg [4:0] ID_Rs = 0;
    reg [4:0] ID_Rt = 0;
    reg ID_WantRsByEX = 0;
    reg ID_NeedRsByEX = 0;
    reg ID_WantRtByEX = 0;
    reg ID_NeedRtByEX = 0;
    reg ID_KernelMode = 0;
    reg [31:0] ID_RestartPC = 0;
    reg ID_IsBDS = 0;
    reg ID_Trap = 0;
    reg ID_TrapCond = 0;
    reg ID_EX_CanErr = 0;
    reg ID_M_CanErr = 0;
    reg [31:0] ID_ReadData1 = 0;
    reg [31:0] ID_ReadData2 = 0;
    reg [16:0] ID_SignExtImm = 0;
    
    // DUT outputs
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
    
    // DUT instantiation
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
    always #5 clock = ~clock;
    
    // Task to apply stimulus and check
    task check_stall_flush;
        input reg stall;
        input reg flush;
        input reg [4:0] aluop;
        input reg memread;
        input reg memwrite;
        input reg regwrite;
        input reg [31:0] readdata1;
        input reg [31:0] readdata2;
        input reg [16:0] signextimm;
        input reg [4:0] rs;
        input reg [4:0] rt;
        input reg wantrs;
        input reg needrs;
        input reg wantrt;
        input reg needrt;
        input reg kernelmode;
        input reg [31:0] restartpc;
        input reg isbds;
        input reg trap;
        input reg trapcond;
        input reg excanerr;
        input reg mcanerr;
        input reg link;
        input reg regdst;
        input reg alusrcimm;
        input reg movn;
        input reg movz;
        input reg llsc;
        input reg membyte;
        input reg memhalf;
        input reg memsignextend;
        input reg left;
        input reg right;
        input reg memtoreg;
        input reg reverseendian;
        
        // Set inputs
        ID_Stall = stall;
        ID_Flush = flush;
        EX_Stall = 0;
        ID_ALUOp = aluop;
        ID_MemRead = memread;
        ID_MemWrite = memwrite;
        ID_RegWrite = regwrite;
        ID_ReadData1 = readdata1;
        ID_ReadData2 = readdata2;
        ID_SignExtImm = signextimm;
        ID_Rs = rs;
        ID_Rt = rt;
        ID_WantRsByEX = wantrs;
        ID_NeedRsByEX = needrs;
        ID_WantRtByEX = wantrt;
        ID_NeedRtByEX = needrt;
        ID_KernelMode = kernelmode;
        ID_RestartPC = restartpc;
        ID_IsBDS = isbds;
        ID_Trap = trap;
        ID_TrapCond = trapcond;
        ID_EX_CanErr = excanerr;
        ID_M_CanErr = mcanerr;
        ID_Link = link;
        ID_RegDst = regdst;
        ID_ALUSrcImm = alusrcimm;
        ID_Movn = movn;
        ID_Movz = movz;
        ID_LLSC = llsc;
        ID_MemByte = membyte;
        ID_MemHalf = memhalf;
        ID_MemSignExtend = memsignextend;
        ID_Left = left;
        ID_Right = right;
        ID_MemtoReg = memtoreg;
        ID_ReverseEndian = reverseendian;
        
        // Wait for rising edge
        @(posedge clock);
        #1; // Sample after edge
        
        // Check cleared signals (per requirement: ALUOp, memory access, register write, trap, error, register-usage)
        if (EX_ALUOp !== 5'b0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ALUOp not cleared");
        if (EX_MemRead !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemRead not cleared");
        if (EX_MemWrite !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemWrite not cleared");
        if (EX_RegWrite !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] RegWrite not cleared");
        if (EX_Trap !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Trap not cleared");
        if (EX_EX_CanErr !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] EX_CanErr not cleared");
        if (EX_M_CanErr !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] M_CanErr not cleared");
        if (EX_WantRsByEX !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] WantRsByEX not cleared");
        if (EX_NeedRsByEX !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] NeedRsByEX not cleared");
        if (EX_WantRtByEX !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] WantRtByEX not cleared");
        if (EX_NeedRtByEX !== 0)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] NeedRtByEX not cleared");
        
        // Check non-cleared signals (these should capture ID inputs)
        if (EX_Rs !== rs)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rs not captured");
        if (EX_Rt !== rt)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rt not captured");
        if (EX_RestartPC !== restartpc)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] RestartPC not captured");
        if (EX_ReadData1 !== readdata1)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData1 not captured");
        if (EX_ReadData2 !== readdata2)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReadData2 not captured");
        if (EX_TrapCond !== trapcond)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] TrapCond not captured");
        if (EX_Link !== link)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Link not captured");
        if (EX_ALUSrcImm !== alusrcimm)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ALUSrcImm not captured");
        if (EX_Movn !== movn)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movn not captured");
        if (EX_Movz !== movz)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Movz not captured");
        if (EX_LLSC !== llsc)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LLSC not captured");
        if (EX_MemByte !== membyte)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemByte not captured");
        if (EX_MemHalf !== memhalf)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemHalf not captured");
        if (EX_MemSignExtend !== memsignextend)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemSignExtend not captured");
        if (EX_Left !== left)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Left not captured");
        if (EX_Right !== right)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Right not captured");
        if (EX_MemtoReg !== memtoreg)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] MemtoReg not captured");
        if (EX_ReverseEndian !== reverseendian)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] ReverseEndian not captured");
        if (EX_IsBDS !== isbds)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] IsBDS not captured");
        if (EX_KernelMode !== kernelmode)
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] KernelMode not captured");
        
        // Check sign-extended immediate
        if (EX_SignExtImm !== {{15{signextimm[16]}}, signextimm})
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] SignExtImm not captured");
        
        // Check derived signals
        if (EX_LinkRegDst !== (link ? 2'b10 : (regdst ? 2'b01 : 2'b00)))
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] LinkRegDst incorrect");
        if (EX_Rd !== signextimm[20:16])
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Rd extraction incorrect");
        if (EX_Shamt !== signextimm[10:6])
            $fatal(1, "FAIL: [REQ_ID_STALL_OR_FLUSH] Shamt extraction incorrect");
    endtask
    
    // Test sequence
    initial begin
        // Reset
        reset = 1;
        #10;
        reset = 0;
        #10;
        
        // Scenario: id_stall_active
        check_stall_flush(1, 0, 5'b10101, 1, 1, 1, 32'hDEADBEEF, 32'hCAFEBABE, 
                         17'h1ABCD, 5'h1A, 5'h1B, 1, 1, 1, 1, 1, 32'h12345678,
                         1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1);
        
        // Scenario: id_flush_active
        check_stall_flush(0, 1, 5'b01010, 0, 0, 0, 32'h11111111, 32'h22222222,
                         17'h0FFFF, 5'h05, 5'h06, 0, 0, 0, 0, 0, 32'h87654321,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        // Scenario: id_stall_with_aluop
        check_stall_flush(1, 0, 5'b11111, 0, 0, 0, 32'hAAAAAAAA, 32'hBBBBBBBB,
                         17'h12345, 5'h10, 5'h11, 0, 0, 0, 0, 0, 32'h55555555,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        // Scenario: id_flush_with_memread
        check_stall_flush(0, 1, 0, 1, 0, 0, 32'h33333333, 32'h44444444,
                         17'h0AAAA, 5'h1F, 5'h1E, 0, 0, 0, 0, 0, 32'h99999999,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        // Scenario: stall_with_register_write
        check_stall_flush(1, 0, 0, 0, 0, 1, 32'h77777777, 32'h88888888,
                         17'h1FFFF, 5'h0A, 5'h0B, 0, 0, 0, 0, 0, 32'hABCDEF01,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        // Scenario: flush_with_memory_write
        check_stall_flush(0, 1, 0, 0, 1, 0, 32'h12341234, 32'h56785678,
                         17'h0CCCC, 5'h03, 5'h04, 0, 0, 0, 0, 0, 32'hFEDCBA98,
                         0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
        
        $display("PASS: [REQ_ID_STALL_OR_FLUSH]");
        $finish;
    end

endmodule
