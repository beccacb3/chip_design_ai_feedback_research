// Testbench for IDEX_Stage: REQ_NORMAL_PASS_THROUGH
// Verifies that when no reset, stall, or flush is asserted,
// all pipeline registers capture the ID inputs on the rising clock edge.

`timescale 1ns / 1ps

module tb_REQ_NORMAL_PASS_THROUGH;

    // DUT signals
    reg         clock;
    reg         reset;
    reg         ID_Flush;
    reg         ID_Stall;
    reg         EX_Stall;
    reg         ID_Link;
    reg         ID_RegDst;
    reg         ID_ALUSrcImm;
    reg  [4:0]  ID_ALUOp;
    reg         ID_Movn;
    reg         ID_Movz;
    reg         ID_LLSC;
    reg         ID_MemRead;
    reg         ID_MemWrite;
    reg         ID_MemByte;
    reg         ID_MemHalf;
    reg         ID_MemSignExtend;
    reg         ID_Left;
    reg         ID_Right;
    reg         ID_RegWrite;
    reg         ID_MemtoReg;
    reg         ID_ReverseEndian;
    reg  [4:0]  ID_Rs;
    reg  [4:0]  ID_Rt;
    reg         ID_WantRsByEX;
    reg         ID_NeedRsByEX;
    reg         ID_WantRtByEX;
    reg         ID_NeedRtByEX;
    reg         ID_KernelMode;
    reg  [31:0] ID_RestartPC;
    reg         ID_IsBDS;
    reg         ID_Trap;
    reg         ID_TrapCond;
    reg         ID_EX_CanErr;
    reg         ID_M_CanErr;
    reg  [31:0] ID_ReadData1;
    reg  [31:0] ID_ReadData2;
    reg  [16:0] ID_SignExtImm;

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

    // DUT instantiation
    IDEX_Stage dut (
        .clock            (clock),
        .reset            (reset),
        .ID_Flush         (ID_Flush),
        .ID_Stall         (ID_Stall),
        .EX_Stall         (EX_Stall),
        .ID_Link          (ID_Link),
        .ID_RegDst        (ID_RegDst),
        .ID_ALUSrcImm     (ID_ALUSrcImm),
        .ID_ALUOp         (ID_ALUOp),
        .ID_Movn          (ID_Movn),
        .ID_Movz          (ID_Movz),
        .ID_LLSC          (ID_LLSC),
        .ID_MemRead       (ID_MemRead),
        .ID_MemWrite      (ID_MemWrite),
        .ID_MemByte       (ID_MemByte),
        .ID_MemHalf       (ID_MemHalf),
        .ID_MemSignExtend (ID_MemSignExtend),
        .ID_Left          (ID_Left),
        .ID_Right         (ID_Right),
        .ID_RegWrite      (ID_RegWrite),
        .ID_MemtoReg      (ID_MemtoReg),
        .ID_ReverseEndian (ID_ReverseEndian),
        .ID_Rs            (ID_Rs),
        .ID_Rt            (ID_Rt),
        .ID_WantRsByEX    (ID_WantRsByEX),
        .ID_NeedRsByEX    (ID_NeedRsByEX),
        .ID_WantRtByEX    (ID_WantRtByEX),
        .ID_NeedRtByEX    (ID_NeedRtByEX),
        .ID_KernelMode    (ID_KernelMode),
        .ID_RestartPC     (ID_RestartPC),
        .ID_IsBDS         (ID_IsBDS),
        .ID_Trap          (ID_Trap),
        .ID_TrapCond      (ID_TrapCond),
        .ID_EX_CanErr     (ID_EX_CanErr),
        .ID_M_CanErr      (ID_M_CanErr),
        .ID_ReadData1     (ID_ReadData1),
        .ID_ReadData2     (ID_ReadData2),
        .ID_SignExtImm    (ID_SignExtImm),
        .EX_Link          (EX_Link),
        .EX_LinkRegDst    (EX_LinkRegDst),
        .EX_ALUSrcImm     (EX_ALUSrcImm),
        .EX_ALUOp         (EX_ALUOp),
        .EX_Movn          (EX_Movn),
        .EX_Movz          (EX_Movz),
        .EX_LLSC          (EX_LLSC),
        .EX_MemRead       (EX_MemRead),
        .EX_MemWrite      (EX_MemWrite),
        .EX_MemByte       (EX_MemByte),
        .EX_MemHalf       (EX_MemHalf),
        .EX_MemSignExtend (EX_MemSignExtend),
        .EX_Left          (EX_Left),
        .EX_Right         (EX_Right),
        .EX_RegWrite      (EX_RegWrite),
        .EX_MemtoReg      (EX_MemtoReg),
        .EX_ReverseEndian (EX_ReverseEndian),
        .EX_Rs            (EX_Rs),
        .EX_Rt            (EX_Rt),
        .EX_WantRsByEX    (EX_WantRsByEX),
        .EX_NeedRsByEX    (EX_NeedRsByEX),
        .EX_WantRtByEX    (EX_WantRtByEX),
        .EX_NeedRtByEX    (EX_NeedRtByEX),
        .EX_KernelMode    (EX_KernelMode),
        .EX_RestartPC     (EX_RestartPC),
        .EX_IsBDS         (EX_IsBDS),
        .EX_Trap          (EX_Trap),
        .EX_TrapCond      (EX_TrapCond),
        .EX_EX_CanErr     (EX_EX_CanErr),
        .EX_M_CanErr      (EX_M_CanErr),
        .EX_ReadData1     (EX_ReadData1),
        .EX_ReadData2     (EX_ReadData2),
        .EX_SignExtImm    (EX_SignExtImm),
        .EX_Rd            (EX_Rd),
        .EX_Shamt         (EX_Shamt)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset with proper initialization
    task apply_reset;
        begin
            // Assert reset for multiple cycles to ensure all registers initialize
            reset <= 1'b1;
            ID_Flush  <= 1'b0;
            ID_Stall  <= 1'b0;
            EX_Stall  <= 1'b0;
            // Initialize all ID inputs to known values during reset
            ID_Link          <= 1'b0;
            ID_RegDst        <= 1'b0;
            ID_ALUSrcImm     <= 1'b0;
            ID_ALUOp         <= 5'b00000;
            ID_Movn          <= 1'b0;
            ID_Movz          <= 1'b0;
            ID_LLSC          <= 1'b0;
            ID_MemRead       <= 1'b0;
            ID_MemWrite      <= 1'b0;
            ID_MemByte       <= 1'b0;
            ID_MemHalf       <= 1'b0;
            ID_MemSignExtend <= 1'b0;
            ID_Left          <= 1'b0;
            ID_Right         <= 1'b0;
            ID_RegWrite      <= 1'b0;
            ID_MemtoReg      <= 1'b0;
            ID_ReverseEndian <= 1'b0;
            ID_Rs            <= 5'b00000;
            ID_Rt            <= 5'b00000;
            ID_WantRsByEX    <= 1'b0;
            ID_NeedRsByEX    <= 1'b0;
            ID_WantRtByEX    <= 1'b0;
            ID_NeedRtByEX    <= 1'b0;
            ID_KernelMode    <= 1'b0;
            ID_RestartPC     <= 32'h00000000;
            ID_IsBDS         <= 1'b0;
            ID_Trap          <= 1'b0;
            ID_TrapCond      <= 1'b0;
            ID_EX_CanErr     <= 1'b0;
            ID_M_CanErr      <= 1'b0;
            ID_ReadData1     <= 32'h00000000;
            ID_ReadData2     <= 32'h00000000;
            ID_SignExtImm    <= 17'b0_0000_0000_0000_0000;
            repeat (3) @(posedge clock);
            // Deassert reset
            reset <= 1'b0;
            // Wait additional cycles for reset to propagate and outputs to stabilize
            repeat (2) @(posedge clock);
        end
    endtask

    // Task to set all ID inputs to a known pattern
    task set_id_inputs(
        input bit         link,
        input bit         regdst,
        input bit         alusrcimm,
        input bit [4:0]   aluop,
        input bit         movn,
        input bit         movz,
        input bit         llsc,
        input bit         memread,
        input bit         memwrite,
        input bit         membyte,
        input bit         memhalf,
        input bit         memsignextend,
        input bit         left,
        input bit         right,
        input bit         regwrite,
        input bit         memtoreg,
        input bit         reverseendian,
        input bit [4:0]   rs,
        input bit [4:0]   rt,
        input bit         wantrsbyex,
        input bit         needrsbyex,
        input bit         wantrtbyex,
        input bit         needrtbyex,
        input bit         kernelmode,
        input bit [31:0]  restartpc,
        input bit         isbds,
        input bit         trap,
        input bit         trapcond,
        input bit         excanerr,
        input bit         mcanerr,
        input bit [31:0]  readdata1,
        input bit [31:0]  readdata2,
        input bit [16:0]  signextimm
    );
        begin
            ID_Link          <= link;
            ID_RegDst        <= regdst;
            ID_ALUSrcImm     <= alusrcimm;
            ID_ALUOp         <= aluop;
            ID_Movn          <= movn;
            ID_Movz          <= movz;
            ID_LLSC          <= llsc;
            ID_MemRead       <= memread;
            ID_MemWrite      <= memwrite;
            ID_MemByte       <= membyte;
            ID_MemHalf       <= memhalf;
            ID_MemSignExtend <= memsignextend;
            ID_Left          <= left;
            ID_Right         <= right;
            ID_RegWrite      <= regwrite;
            ID_MemtoReg      <= memtoreg;
            ID_ReverseEndian <= reverseendian;
            ID_Rs            <= rs;
            ID_Rt            <= rt;
            ID_WantRsByEX    <= wantrsbyex;
            ID_NeedRsByEX    <= needrsbyex;
            ID_WantRtByEX    <= wantrtbyex;
            ID_NeedRtByEX    <= needrtbyex;
            ID_KernelMode    <= kernelmode;
            ID_RestartPC     <= restartpc;
            ID_IsBDS         <= isbds;
            ID_Trap          <= trap;
            ID_TrapCond      <= trapcond;
            ID_EX_CanErr     <= excanerr;
            ID_M_CanErr      <= mcanerr;
            ID_ReadData1     <= readdata1;
            ID_ReadData2     <= readdata2;
            ID_SignExtImm    <= signextimm;
        end
    endtask

    // Task to check all EX outputs against expected values
    task check_ex_outputs(
        input string       test_name,
        input bit          exp_link,
        input bit [1:0]    exp_linkregdst,
        input bit          exp_alusrcimm,
        input bit [4:0]    exp_aluop,
        input bit          exp_movn,
        input bit          exp_movz,
        input bit          exp_llsc,
        input bit          exp_memread,
        input bit          exp_memwrite,
        input bit          exp_membyte,
        input bit          exp_memhalf,
        input bit          exp_memsignextend,
        input bit          exp_left,
        input bit          exp_right,
        input bit          exp_regwrite,
        input bit          exp_memtoreg,
        input bit          exp_reverseendian,
        input bit [4:0]    exp_rs,
        input bit [4:0]    exp_rt,
        input bit          exp_wantrsbyex,
        input bit          exp_needrsbyex,
        input bit          exp_wantrtbyex,
        input bit          exp_needrtbyex,
        input bit          exp_kernelmode,
        input bit [31:0]   exp_restartpc,
        input bit          exp_isbds,
        input bit          exp_trap,
        input bit          exp_trapcond,
        input bit          exp_excanerr,
        input bit          exp_mcanerr,
        input bit [31:0]   exp_readdata1,
        input bit [31:0]   exp_readdata2,
        input bit [31:0]   exp_signextimm,
        input bit [4:0]    exp_rd,
        input bit [4:0]    exp_shamt
    );
        begin
            if (EX_Link !== exp_link)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Link mismatch. Expected %b, got %b", test_name, exp_link, EX_Link);
            if (EX_LinkRegDst !== exp_linkregdst)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LinkRegDst mismatch. Expected %b, got %b", test_name, exp_linkregdst, EX_LinkRegDst);
            if (EX_ALUSrcImm !== exp_alusrcimm)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUSrcImm mismatch. Expected %b, got %b", test_name, exp_alusrcimm, EX_ALUSrcImm);
            if (EX_ALUOp !== exp_aluop)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ALUOp mismatch. Expected %b, got %b", test_name, exp_aluop, EX_ALUOp);
            if (EX_Movn !== exp_movn)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movn mismatch. Expected %b, got %b", test_name, exp_movn, EX_Movn);
            if (EX_Movz !== exp_movz)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Movz mismatch. Expected %b, got %b", test_name, exp_movz, EX_Movz);
            if (EX_LLSC !== exp_llsc)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_LLSC mismatch. Expected %b, got %b", test_name, exp_llsc, EX_LLSC);
            if (EX_MemRead !== exp_memread)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemRead mismatch. Expected %b, got %b", test_name, exp_memread, EX_MemRead);
            if (EX_MemWrite !== exp_memwrite)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemWrite mismatch. Expected %b, got %b", test_name, exp_memwrite, EX_MemWrite);
            if (EX_MemByte !== exp_membyte)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemByte mismatch. Expected %b, got %b", test_name, exp_membyte, EX_MemByte);
            if (EX_MemHalf !== exp_memhalf)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemHalf mismatch. Expected %b, got %b", test_name, exp_memhalf, EX_MemHalf);
            if (EX_MemSignExtend !== exp_memsignextend)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemSignExtend mismatch. Expected %b, got %b", test_name, exp_memsignextend, EX_MemSignExtend);
            if (EX_Left !== exp_left)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Left mismatch. Expected %b, got %b", test_name, exp_left, EX_Left);
            if (EX_Right !== exp_right)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Right mismatch. Expected %b, got %b", test_name, exp_right, EX_Right);
            if (EX_RegWrite !== exp_regwrite)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RegWrite mismatch. Expected %b, got %b", test_name, exp_regwrite, EX_RegWrite);
            if (EX_MemtoReg !== exp_memtoreg)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_MemtoReg mismatch. Expected %b, got %b", test_name, exp_memtoreg, EX_MemtoReg);
            if (EX_ReverseEndian !== exp_reverseendian)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReverseEndian mismatch. Expected %b, got %b", test_name, exp_reverseendian, EX_ReverseEndian);
            if (EX_Rs !== exp_rs)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rs mismatch. Expected %b, got %b", test_name, exp_rs, EX_Rs);
            if (EX_Rt !== exp_rt)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rt mismatch. Expected %b, got %b", test_name, exp_rt, EX_Rt);
            if (EX_WantRsByEX !== exp_wantrsbyex)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRsByEX mismatch. Expected %b, got %b", test_name, exp_wantrsbyex, EX_WantRsByEX);
            if (EX_NeedRsByEX !== exp_needrsbyex)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRsByEX mismatch. Expected %b, got %b", test_name, exp_needrsbyex, EX_NeedRsByEX);
            if (EX_WantRtByEX !== exp_wantrtbyex)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_WantRtByEX mismatch. Expected %b, got %b", test_name, exp_wantrtbyex, EX_WantRtByEX);
            if (EX_NeedRtByEX !== exp_needrtbyex)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_NeedRtByEX mismatch. Expected %b, got %b", test_name, exp_needrtbyex, EX_NeedRtByEX);
            if (EX_KernelMode !== exp_kernelmode)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_KernelMode mismatch. Expected %b, got %b", test_name, exp_kernelmode, EX_KernelMode);
            if (EX_RestartPC !== exp_restartpc)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_RestartPC mismatch. Expected %h, got %h", test_name, exp_restartpc, EX_RestartPC);
            if (EX_IsBDS !== exp_isbds)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_IsBDS mismatch. Expected %b, got %b", test_name, exp_isbds, EX_IsBDS);
            if (EX_Trap !== exp_trap)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Trap mismatch. Expected %b, got %b", test_name, exp_trap, EX_Trap);
            if (EX_TrapCond !== exp_trapcond)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_TrapCond mismatch. Expected %b, got %b", test_name, exp_trapcond, EX_TrapCond);
            if (EX_EX_CanErr !== exp_excanerr)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_EX_CanErr mismatch. Expected %b, got %b", test_name, exp_excanerr, EX_EX_CanErr);
            if (EX_M_CanErr !== exp_mcanerr)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_M_CanErr mismatch. Expected %b, got %b", test_name, exp_mcanerr, EX_M_CanErr);
            if (EX_ReadData1 !== exp_readdata1)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData1 mismatch. Expected %h, got %h", test_name, exp_readdata1, EX_ReadData1);
            if (EX_ReadData2 !== exp_readdata2)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_ReadData2 mismatch. Expected %h, got %h", test_name, exp_readdata2, EX_ReadData2);
            if (EX_SignExtImm !== exp_signextimm)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_SignExtImm mismatch. Expected %h, got %h", test_name, exp_signextimm, EX_SignExtImm);
            if (EX_Rd !== exp_rd)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Rd mismatch. Expected %b, got %b", test_name, exp_rd, EX_Rd);
            if (EX_Shamt !== exp_shamt)
                $fatal(1, "FAIL: [REQ_NORMAL_PASS_THROUGH] %s: EX_Shamt mismatch. Expected %b, got %b", test_name, exp_shamt, EX_Shamt);
        end
    endtask

    // Function to compute expected EX_SignExtImm from ID_SignExtImm
    function automatic [31:0] compute_signextimm(input [16:0] id_signextimm);
        begin
            compute_signextimm = {{15{id_signextimm[16]}}, id_signextimm};
        end
    endfunction

    // Function to compute expected EX_LinkRegDst
    function automatic [1:0] compute_linkregdst(input bit link, input bit regdst);
        begin
            if (link)
                compute_linkregdst = 2'b10;
            else if (regdst)
                compute_linkregdst = 2'b01;
            else
                compute_linkregdst = 2'b00;
        end
    endfunction

    // Function to compute expected EX_Rd (bits 15:11 of sign-extended immediate)
    function automatic [4:0] compute_rd(input [16:0] id_signextimm);
        begin
            compute_rd = id_signextimm[15:11];
        end
    endfunction

    // Function to compute expected EX_Shamt (bits 10:6 of sign-extended immediate)
    function automatic [4:0] compute_shamt(input [16:0] id_signextimm);
        begin
            compute_shamt = id_signextimm[10:6];
        end
    endfunction

    // Task to run a single normal pass-through test
    task run_normal_test(
        input string       test_name,
        input bit          link,
        input bit          regdst,
        input bit          alusrcimm,
        input bit [4:0]    aluop,
        input bit          movn,
        input bit          movz,
        input bit          llsc,
        input bit          memread,
        input bit          memwrite,
        input bit          membyte,
        input bit          memhalf,
        input bit          memsignextend,
        input bit          left,
        input bit          right,
        input bit          regwrite,
        input bit          memtoreg,
        input bit          reverseendian,
        input bit [4:0]    rs,
        input bit [4:0]    rt,
        input bit          wantrsbyex,
        input bit          needrsbyex,
        input bit          wantrtbyex,
        input bit          needrtbyex,
        input bit          kernelmode,
        input bit [31:0]   restartpc,
        input bit          isbds,
        input bit          trap,
        input bit          trapcond,
        input bit          excanerr,
        input bit          mcanerr,
        input bit [31:0]   readdata1,
        input bit [31:0]   readdata2,
        input bit [16:0]   signextimm
    );
        reg [31:0] exp_signextimm;
        reg [1:0]  exp_linkregdst;
        reg [4:0]  exp_rd;
        reg [4:0]  exp_shamt;

        begin
            // Ensure control signals are deasserted for normal pass-through
            ID_Flush <= 1'b0;
            ID_Stall <= 1'b0;
            EX_Stall <= 1'b0;

            // Set ID inputs on negedge to avoid race with DUT sampling on posedge
            @(negedge clock);
            set_id_inputs(link, regdst, alusrcimm, aluop, movn, movz, llsc,
                          memread, memwrite, membyte, memhalf, memsignextend,
                          left, right, regwrite, memtoreg, reverseendian,
                          rs, rt, wantrsbyex, needrsbyex, wantrtbyex, needrtbyex,
                          kernelmode, restartpc, isbds, trap, trapcond,
                          excanerr, mcanerr, readdata1, readdata2, signextimm);

            // Wait for posedge clock to capture inputs into pipeline registers
            @(posedge clock);
            // Small delay to allow outputs to propagate
            #1;

            // Compute expected values
            exp_signextimm = compute_signextimm(signextimm);
            exp_linkregdst = compute_linkregdst(link, regdst);
            exp_rd         = compute_rd(signextimm);
            exp_shamt      = compute_shamt(signextimm);

            // Check outputs
            check_ex_outputs(test_name,
                             link, exp_linkregdst, alusrcimm, aluop,
                             movn, movz, llsc, memread, memwrite, membyte, memhalf,
                             memsignextend, left, right, regwrite, memtoreg, reverseendian,
                             rs, rt, wantrsbyex, needrsbyex, wantrtbyex, needrtbyex,
                             kernelmode, restartpc, isbds, trap, trapcond,
                             excanerr, mcanerr, readdata1, readdata2,
                             exp_signextimm, exp_rd, exp_shamt);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;
        reset = 1'b0;
        ID_Flush  = 1'b0;
        ID_Stall  = 1'b0;
        EX_Stall  = 1'b0;

        // Apply reset with proper initialization
        apply_reset;

        // ------------------------------------------------------------
        // Scenario: normal_operation
        // Simple pass-through with minimal control signals asserted
        // ------------------------------------------------------------
        run_normal_test("normal_operation",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_0000_0000_0000_0000
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_data
        // Pass-through with non-zero data values
        // ------------------------------------------------------------
        run_normal_test("normal_with_data",
            1'b0, 1'b1, 1'b1, 5'b11111,
            1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0,
            5'b10101, 5'b01010,
            1'b1, 1'b0, 1'b0, 1'b1,
            1'b1, 32'hDEADBEEF,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h12345678, 32'h9ABCDEF0,
            17'b1_1010_1010_1010_1010
        );

        // ------------------------------------------------------------
        // Scenario: normal_with_control
        // Pass-through with various control signals asserted
        // ------------------------------------------------------------
        run_normal_test("normal_with_control",
            1'b1, 1'b0, 1'b0, 5'b01010,
            1'b1, 1'b0, 1'b1,
            1'b0, 1'b1, 1'b1, 1'b0,
            1'b1, 1'b1, 1'b0,
            1'b0, 1'b1, 1'b1,
            5'b11111, 5'b00000,
            1'b0, 1'b1, 1'b1, 1'b0,
            1'b0, 32'hFFFFFFFF,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1,
            32'h0000FFFF, 32'hFFFF0000,
            17'b0_0101_0101_0101_0101
        );

        // Additional corner case: all ones
        run_normal_test("all_ones",
            1'b1, 1'b1, 1'b1, 5'b11111,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1,
            5'b11111, 5'b11111,
            1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 32'hFFFFFFFF,
            1'b1, 1'b1, 1'b1,
            1'b1, 1'b1,
            32'hFFFFFFFF, 32'hFFFFFFFF,
            17'b1_1111_1111_1111_1111
        );

        // Additional corner case: link with regdst=1 (link overrides)
        run_normal_test("link_override_regdst",
            1'b1, 1'b1, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_0000_0000_0000_0000
        );

        // Additional corner case: sign extension with positive value
        run_normal_test("signext_positive",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b0_1111_1111_1111_1111
        );

        // Additional corner case: sign extension with negative value
        run_normal_test("signext_negative",
            1'b0, 1'b0, 1'b0, 5'b00000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0,
            5'b00000, 5'b00000,
            1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 32'h00000000,
            1'b0, 1'b0, 1'b0,
            1'b0, 1'b0,
            32'h00000000, 32'h00000000,
            17'b1_0000_0000_0000_0000
        );

        // All tests passed
        $display("PASS: [REQ_NORMAL_PASS_THROUGH]");
        $finish;
    end

endmodule
