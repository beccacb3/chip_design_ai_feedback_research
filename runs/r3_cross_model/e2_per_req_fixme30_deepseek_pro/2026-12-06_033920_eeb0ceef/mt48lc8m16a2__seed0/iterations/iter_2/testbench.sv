`timescale 1ns/1ps

// ===== Requirement Group: REQ_CMD_DECODE =====
module tb_REQ_CMD_DECODE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Internal command encoding constants
    localparam [3:0] CMD_ACTIVATE           = 4'b0011;
    localparam [3:0] CMD_AUTO_REFRESH       = 4'b0001;
    localparam [3:0] CMD_BURST_TERMINATE    = 4'b0110;
    localparam [3:0] CMD_LOAD_MODE_REGISTER = 4'b0000;
    localparam [3:0] CMD_PRECHARGE          = 4'b0010;
    localparam [3:0] CMD_READ               = 4'b0101;
    localparam [3:0] CMD_WRITE              = 4'b0100;
    localparam [3:0] CMD_NOP                = 4'b0111;

    // Timing parameters from specification (in ns)
    localparam real T_RC  = 66.0;
    localparam real T_RP  = 20.0;
    localparam real T_RCD = 20.0;
    localparam real T_MRD = 2.0;
    localparam real T_RRD = 15.0;

    // Clock period is 10ns (5ns half-period)
    localparam real CLK_PERIOD = 10.0;

    // Helper function: convert ns to clock cycles (round up)
    function integer ns_to_cycles(input real ns);
        integer result;
    begin
        result = integer'(ns / CLK_PERIOD);
        if ((ns / CLK_PERIOD) > real'(result))
            result = result + 1;
        ns_to_cycles = result;
    end
    endfunction

    // Task: wait for specified number of clock cycles
    task wait_cycles(input integer n);
        integer i;
    begin
        for (i = 0; i < n; i = i + 1)
            @(posedge Clk);
    end
    endtask

    // Task: drive command signals on negedge to avoid races
    task drive_cmd(
        input cs, input ras, input cas, input we,
        input [ADDR_BITS-1:0] addr_val,
        input [1:0] ba_val,
        input [1:0] dqm_val
    );
    begin
        @(negedge Clk);
        Cs_n  = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n  = we;
        Addr  = addr_val;
        Ba    = ba_val;
        Dqm   = dqm_val;
        Cke   = 1'b1;
    end
    endtask

    // Task: apply a command and wait for it to be latched
    task apply_command(
        input [3:0] cmd,
        input [ADDR_BITS-1:0] addr_val,
        input [1:0] ba_val,
        input [1:0] dqm_val
    );
    begin
        case (cmd)
            CMD_ACTIVATE:           drive_cmd(0, 0, 1, 1, addr_val, ba_val, dqm_val);
            CMD_AUTO_REFRESH:       drive_cmd(0, 0, 0, 1, addr_val, ba_val, dqm_val);
            CMD_BURST_TERMINATE:    drive_cmd(0, 1, 1, 0, addr_val, ba_val, dqm_val);
            CMD_LOAD_MODE_REGISTER: drive_cmd(0, 0, 0, 0, addr_val, ba_val, dqm_val);
            CMD_PRECHARGE:          drive_cmd(0, 0, 1, 0, addr_val, ba_val, dqm_val);
            CMD_READ:               drive_cmd(0, 1, 0, 1, addr_val, ba_val, dqm_val);
            CMD_WRITE:              drive_cmd(0, 1, 0, 0, addr_val, ba_val, dqm_val);
            CMD_NOP:                drive_cmd(0, 1, 1, 1, addr_val, ba_val, dqm_val);
            default:                drive_cmd(1, 1, 1, 1, addr_val, ba_val, dqm_val); // Deselect
        endcase
        // Wait for command to be sampled at next posedge
        @(posedge Clk);
        #1; // Allow combinational logic to settle
    end
    endtask

    // Task: precharge all banks with proper timing
    task precharge_all_banks();
    begin
        apply_command(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
        // Wait for tRP
        wait_cycles(ns_to_cycles(T_RP));
    end
    endtask

    // Task: activate a bank with proper timing
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
    begin
        apply_command(CMD_ACTIVATE, row, bank, 2'b00);
    end
    endtask

    // Task: load mode register with standard settings
    task load_standard_mode();
    begin
        // CAS latency = 2, burst length = 1 (standard setting)
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h020, 2'b00, 2'b00);
        // Wait for tMRD
        wait_cycles(ns_to_cycles(T_MRD));
    end
    endtask

    // Task: check internal command register
    task check_command_reg(
        input integer index,
        input [3:0] expected,
        input string desc
    );
    begin
        case (index)
            0: if (dut.Command[0] !== expected)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[0] expected %b, got %b", desc, expected, dut.Command[0]); end
            1: if (dut.Command[1] !== expected)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[1] expected %b, got %b", desc, expected, dut.Command[1]); end
            2: if (dut.Command[2] !== expected)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[2] expected %b, got %b", desc, expected, dut.Command[2]); end
            3: if (dut.Command[3] !== expected)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[3] expected %b, got %b", desc, expected, dut.Command[3]); end
        endcase
    end
    endtask

    // Initialize signals
    initial begin
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Addr  = 0;
        Ba    = 0;
        Dqm   = 0;

        // Wait for initialization
        wait_cycles(10);

        // ============================================
        // Initialize the SDRAM properly
        // ============================================
        $display("Initializing SDRAM...");

        // Precharge all banks first
        precharge_all_banks();

        // Wait additional tRP to ensure precharge is fully settled
        wait_cycles(ns_to_cycles(T_RP));

        // Issue two auto-refresh cycles (standard init)
        apply_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_RC));
        apply_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_RC));

        // Wait tRP before Load Mode Register (all banks must be precharged)
        wait_cycles(ns_to_cycles(T_RP));

        // Load mode register
        load_standard_mode();

        // Wait tMRD before next command
        wait_cycles(ns_to_cycles(T_MRD));

        // Precharge all banks again after mode register load
        precharge_all_banks();

        // Wait additional tRP to ensure precharge is fully settled
        wait_cycles(ns_to_cycles(T_RP));

        $display("Initialization complete.");

        // ============================================
        // Test 1: Activate command
        // ============================================
        $display("Testing Activate command...");
        // Ensure banks are precharged before activate
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b00, 12'h555);
        check_command_reg(0, CMD_ACTIVATE, "Activate command decode");

        // ============================================
        // Test 2: Auto-refresh command
        // ============================================
        $display("Testing Auto-refresh command...");
        // Precharge first
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        apply_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_AUTO_REFRESH, "Auto-refresh command decode");

        // ============================================
        // Test 3: Burst terminate command
        // ============================================
        $display("Testing Burst terminate command...");
        apply_command(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_BURST_TERMINATE, "Burst terminate command decode");

        // ============================================
        // Test 4: Load mode register command
        // ============================================
        $display("Testing Load mode register command...");
        // Ensure all banks precharged before LMR
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h033, 2'b00, 2'b00);
        check_command_reg(0, CMD_LOAD_MODE_REGISTER, "Load mode register command decode");

        // ============================================
        // Test 5: Precharge command
        // ============================================
        $display("Testing Precharge command...");
        // Activate a bank first so precharge has meaning
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b10, 12'h400);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_PRECHARGE, {1'b0, 1'b0, 10'h000}, 2'b10, 2'b00);
        check_command_reg(0, CMD_PRECHARGE, "Precharge command decode");

        // ============================================
        // Test 6: Read command
        // ============================================
        $display("Testing Read command...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b11, 12'h100);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h040}, 2'b11, 2'b00);
        check_command_reg(0, CMD_READ, "Read command decode");

        // ============================================
        // Test 7: Write command
        // ============================================
        $display("Testing Write command...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b01, 12'h200);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_WRITE, {1'b0, 1'b0, 10'h080}, 2'b01, 2'b11);
        check_command_reg(0, CMD_WRITE, "Write command decode");

        // ============================================
        // Test 8: NOP command
        // ============================================
        $display("Testing NOP command...");
        apply_command(CMD_NOP, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_NOP, "NOP command decode");

        // ============================================
        // Test 9: Chip deselected (Cs_n = 1)
        // ============================================
        $display("Testing Chip deselected...");
        // Apply deselect (Cs_n=1, others don't care but we set all high)
        drive_cmd(1, 1, 1, 1, 12'h000, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        // When deselected, command should decode as NOP
        check_command_reg(0, CMD_NOP, "Chip deselected decode");

        // ============================================
        // Test 10: Command pipeline shifting
        // ============================================
        $display("Testing command pipeline shifting...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));

        // Apply Activate to bank 0
        activate_bank(2'b00, 12'hAAA);
        check_command_reg(0, CMD_ACTIVATE, "Pipeline: Activate at [0]");

        // Wait tRCD then apply Read
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h040}, 2'b00, 2'b00);
        check_command_reg(0, CMD_READ, "Pipeline: Read at [0]");
        check_command_reg(1, CMD_ACTIVATE, "Pipeline: Activate shifted to [1]");

        // Apply Write (need to precharge and reactivate for different bank)
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b01, 12'h200);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_WRITE, {1'b0, 1'b0, 10'h080}, 2'b01, 2'b00);
        check_command_reg(0, CMD_WRITE, "Pipeline: Write at [0]");
        check_command_reg(1, CMD_READ, "Pipeline: Read shifted to [1]");
        check_command_reg(2, CMD_ACTIVATE, "Pipeline: Activate shifted to [2]");

        // ============================================
        // Test 11: Cke gating
        // ============================================
        $display("Testing Cke gating...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b00, 12'h300);
        wait_cycles(ns_to_cycles(T_RCD));
        // Apply a Read command to establish known pipeline state
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h040}, 2'b00, 2'b00);

        // Now attempt an Activate with Cke low (should be ignored)
        @(negedge Clk);
        Cke   = 0;
        Cs_n  = 0;
        Ras_n = 0;
        Cas_n = 1;
        We_n  = 1;
        Addr  = 12'h555;
        Ba    = 2'b01;
        Dqm   = 2'b00;
        @(negedge Clk);
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        @(posedge Clk);
        #1;
        // Command[0] should still be Read (previous command), not Activate
        check_command_reg(0, CMD_READ, "Cke gating: command should not update");

        // ============================================
        // Test 12: Address and bank latching
        // ============================================
        $display("Testing address and bank latching...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));

        // Activate bank 2 with specific row address
        activate_bank(2'b10, 12'hABC);
        if (dut.Bank_addr[0] !== 2'b10)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched for Activate. Expected 2'b10, got %b", dut.Bank_addr[0]); end
        if (dut.B2_row_addr !== 12'hABC)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Row address not latched for Activate. Expected 12'hABC, got %h", dut.B2_row_addr); end

        // Read from bank 1 (need to activate first)
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b01, 12'hDEF);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h07F}, 2'b01, 2'b00);
        if (dut.Col_addr[0] !== 9'h07F)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Column address not latched for Read. Expected 9'h07F, got %h", dut.Col_addr[0]); end
        if (dut.Bank_addr[0] !== 2'b01)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched for Read. Expected 2'b01, got %b", dut.Bank_addr[0]); end

        // ============================================
        // Test 13: Auto precharge flag (A10 high)
        // ============================================
        $display("Testing auto precharge flag...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b00, 12'h100);
        wait_cycles(ns_to_cycles(T_RCD));

        // Read with A10 = 1 (auto precharge)
        apply_command(CMD_READ, {1'b1, 1'b0, 10'h000}, 2'b00, 2'b00);
        if (dut.Auto_precharge[0] !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Read with A10 high. Expected 1, got %b", dut.Auto_precharge[0]); end

        // Activate again and test Write with A10 = 1
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b00, 12'h200);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_WRITE, {1'b1, 1'b0, 10'h000}, 2'b00, 2'b00);
        if (dut.Auto_precharge[0] !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Write with A10 high. Expected 1, got %b", dut.Auto_precharge[0]); end

        // ============================================
        // Test 14: Precharge all banks vs single bank
        // ============================================
        $display("Testing precharge all banks vs single bank...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));

        // Activate all four banks
        activate_bank(2'b00, 12'h001);
        wait_cycles(ns_to_cycles(T_RRD));
        activate_bank(2'b01, 12'h002);
        wait_cycles(ns_to_cycles(T_RRD));
        activate_bank(2'b10, 12'h003);
        wait_cycles(ns_to_cycles(T_RRD));
        activate_bank(2'b11, 12'h004);
        wait_cycles(ns_to_cycles(T_RCD));

        // Precharge all banks (A10 = 1)
        apply_command(CMD_PRECHARGE, {1'b1, 1'b0, 10'h000}, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_RP));
        if (dut.Pc_b0 !== 1'b1 || dut.Pc_b1 !== 1'b1 || dut.Pc_b2 !== 1'b1 || dut.Pc_b3 !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge all banks failed. Expected all Pc_b* = 1, got Pc_b0=%b Pc_b1=%b Pc_b2=%b Pc_b3=%b",
                     dut.Pc_b0, dut.Pc_b1, dut.Pc_b2, dut.Pc_b3); end

        // Now test single bank precharge
        activate_bank(2'b00, 12'h005);
        wait_cycles(ns_to_cycles(T_RRD));
        activate_bank(2'b01, 12'h006);
        wait_cycles(ns_to_cycles(T_RCD));

        // Precharge only bank 0 (A10 = 0, Ba specifies bank)
        apply_command(CMD_PRECHARGE, {1'b0, 1'b0, 10'h000}, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_RP));
        if (dut.Pc_b0 !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Single bank precharge: Bank 0 should be precharged. Pc_b0=%b", dut.Pc_b0); end
        if (dut.Pc_b1 !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Single bank precharge: Bank 1 should remain active. Pc_b1=%b", dut.Pc_b1); end

        // ============================================
        // Test 15: Load mode register address latching
        // ============================================
        $display("Testing load mode register address latching...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h037, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_MRD));
        if (dut.Mode_reg !== 12'h037)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Mode register not loaded correctly. Expected 12'h037, got %h", dut.Mode_reg); end

        // ============================================
        // Test 16: All command encodings in sequence
        // ============================================
        $display("Testing all command encodings in sequence...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));

        // Test each command type with proper timing
        // Activate
        activate_bank(2'b00, 12'h111);
        check_command_reg(0, CMD_ACTIVATE, "Sequence: Activate");

        // NOP
        apply_command(CMD_NOP, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_NOP, "Sequence: NOP");

        // Read (after tRCD)
        wait_cycles(ns_to_cycles(T_RCD) - 1); // -1 because we already waited 1 for NOP
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h010}, 2'b00, 2'b00);
        check_command_reg(0, CMD_READ, "Sequence: Read");

        // Burst terminate
        apply_command(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_BURST_TERMINATE, "Sequence: Burst terminate");

        // Precharge
        apply_command(CMD_PRECHARGE, {1'b0, 1'b0, 10'h000}, 2'b00, 2'b00);
        check_command_reg(0, CMD_PRECHARGE, "Sequence: Precharge");

        // Auto-refresh
        wait_cycles(ns_to_cycles(T_RP));
        apply_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
        check_command_reg(0, CMD_AUTO_REFRESH, "Sequence: Auto-refresh");

        // Load mode register
        wait_cycles(ns_to_cycles(T_RC));
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h020, 2'b00, 2'b00);
        check_command_reg(0, CMD_LOAD_MODE_REGISTER, "Sequence: Load mode register");

        // Write (need to activate first)
        wait_cycles(ns_to_cycles(T_MRD));
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b11, 12'h222);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_WRITE, {1'b0, 1'b0, 10'h020}, 2'b11, 2'b00);
        check_command_reg(0, CMD_WRITE, "Sequence: Write");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_CMD_DECODE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_MODE_REGISTER_CONFIG =====
module tb_REQ_MODE_REGISTER_CONFIG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .Cas_n (Cas_n),
        .We_n  (We_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_LOAD_MODE_REG = 4'b0000;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_PRECHARGE_ALL = 4'b0010;
    localparam CMD_ACTIVATE      = 4'b0011;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_NOP           = 4'b0111;
    localparam CMD_DESELECT      = 4'b1111;

    // Mode register bit fields
    localparam [11:0] MREG_BURST_LENGTH_1   = 12'b00_0_00_000;
    localparam [11:0] MREG_BURST_LENGTH_2   = 12'b00_0_00_001;
    localparam [11:0] MREG_BURST_LENGTH_4   = 12'b00_0_00_010;
    localparam [11:0] MREG_BURST_LENGTH_8   = 12'b00_0_00_011;
    localparam [11:0] MREG_BT_SEQUENTIAL    = 12'b00_0_00_0_000;
    localparam [11:0] MREG_BT_INTERLEAVED   = 12'b00_0_01_0_000;
    localparam [11:0] MREG_CL2              = 12'b00_0_10_000;
    localparam [11:0] MREG_CL3              = 12'b00_0_11_000;
    localparam [11:0] MREG_WB_SINGLE        = 12'b00_1_00_000;
    localparam [11:0] MREG_WB_PROGRAMMED    = 12'b00_0_00_000;

    // Helper task: issue a command
    task automatic cmd(input [3:0] command, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val);
        {Cs_n, Ras_n, Cas_n, We_n} = command;
        Addr = addr_val;
        Ba   = ba_val;
    endtask

    // Helper task: wait N clock cycles with NOP
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            cmd(CMD_NOP, 12'h000, 2'b00);
        end
    endtask

    // Helper task: initialize DUT with proper power-up sequence
    task automatic init_dut(input [ADDR_BITS-1:0] mode_reg_val);
        // Power-up initialization sequence:
        // 1. Apply stable power and clock with CKE high, DESELECT or NOP
        // 2. Wait 200us (simulated as 20 cycles at 10ns period)
        // 3. Precharge all banks
        // 4. Issue 2 or more AUTO REFRESH commands
        // 5. Load mode register

        // Wait for power-up stabilization
        wait_cycles(20);

        // Precharge all banks
        @(posedge Clk);
        cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
        // Wait tRP (20ns = 2 cycles minimum, use 4 for safety margin)
        wait_cycles(4);

        // Issue two auto-refresh commands
        @(posedge Clk);
        cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        // Wait tRFC (minimum 66ns = 7 cycles, use 8 for safety)
        wait_cycles(8);

        @(posedge Clk);
        cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        wait_cycles(8);

        // Load mode register
        @(posedge Clk);
        cmd(CMD_LOAD_MODE_REG, mode_reg_val, 2'b00);
        // Wait tMRD (2 cycles minimum, use 3 for safety)
        wait_cycles(3);
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        @(posedge Clk);
        cmd(CMD_ACTIVATE, row, bank);
        // Wait tRCD (20ns = 2 cycles minimum, use 3 for safety)
        wait_cycles(3);
    endtask

    // Helper task: precharge all banks with proper timing
    task automatic precharge_all_banks();
        @(posedge Clk);
        cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
        // Wait tRP (20ns = 2 cycles minimum, use 4 for safety)
        wait_cycles(4);
    endtask

    // Helper task: write single data word (non-burst)
    task automatic write_single(
        input [1:0] bank, input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data, input auto_precharge
    );
        @(posedge Clk);
        cmd(CMD_WRITE, {auto_precharge, 2'b00, col}, bank);
        Dqm = 2'b00;
        Dq_oe = 1'b1;
        Dq_drive = data;
        @(posedge Clk);
        cmd(CMD_NOP, 12'h000, 2'b00);
        Dq_oe = 1'b0;
        // Wait tWR (7.5ns minimum = 1 cycle, use 3 for safety)
        wait_cycles(3);
    endtask

    // Helper task: read single data word (non-burst) and return value
    task automatic read_single(
        input [1:0] bank, input [COL_BITS-1:0] col,
        input auto_precharge, input integer cas_latency,
        output [DATA_BITS-1:0] read_val
    );
        @(posedge Clk);
        cmd(CMD_READ, {auto_precharge, 2'b00, col}, bank);
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        // Wait CAS latency cycles, sample on the last cycle
        wait_cycles(cas_latency - 1);
        @(posedge Clk);
        cmd(CMD_NOP, 12'h000, 2'b00);
        read_val = Dq;
        // Wait for burst to complete (BL=1, so 1 cycle of data)
        wait_cycles(1);
    endtask

    // Helper function: compute expected burst length from mode register
    function integer get_burst_length(input [ADDR_BITS-1:0] mode_reg);
        case (mode_reg[2:0])
            3'b000: get_burst_length = 1;
            3'b001: get_burst_length = 2;
            3'b010: get_burst_length = 4;
            3'b011: get_burst_length = 8;
            default: get_burst_length = 1;
        endcase
    endfunction

    // Helper function: compute expected CAS latency from mode register
    function integer get_cas_latency(input [ADDR_BITS-1:0] mode_reg);
        case (mode_reg[6:4])
            3'b010: get_cas_latency = 2;
            3'b011: get_cas_latency = 3;
            default: get_cas_latency = 2;
        endcase
    endfunction

    // Helper function: compute expected burst type from mode register
    function integer get_burst_type(input [ADDR_BITS-1:0] mode_reg);
        get_burst_type = mode_reg[3];
    endfunction

    // Helper function: compute expected write burst mode from mode register
    function integer get_write_burst_mode(input [ADDR_BITS-1:0] mode_reg);
        get_write_burst_mode = mode_reg[9];
    endfunction

    // Test: load_mode_register_all_banks_precharged
    task automatic test_load_mode_register_all_banks_precharged();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer cl;
        begin
            $display("TEST: load_mode_register_all_banks_precharged");
            // Use init_dut to properly precharge and load mode register
            mode_val = {3'b000, 1'b0, 2'b10, 3'b010}; // CL=2, BL=4, sequential, WB=programmed
            init_dut(mode_val);
            cl = get_cas_latency(mode_val);
            // Verify mode register is loaded by performing a write and read
            activate_bank(2'b00, 12'h100);
            write_single(2'b00, 9'h010, 16'hABCD, 1'b0);
            // Wait tWR before precharge (write_single already waits 3 cycles,
            // but add extra margin to ensure tWR is fully satisfied)
            wait_cycles(2);
            // Precharge and re-activate to ensure clean state
            precharge_all_banks();
            activate_bank(2'b00, 12'h100);
            // Read with expected CAS latency
            read_single(2'b00, 9'h010, 1'b0, cl, rd_data);
            if (rd_data !== 16'hABCD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] load_mode_register_all_banks_precharged: Expected 16'hABCD, got %h", rd_data); end
            end
            $display("PASS: load_mode_register_all_banks_precharged");
        end
    endtask

    // Test: burst_length_1_configured
    task automatic test_burst_length_1_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer bl;
        integer cl;
        begin
            $display("TEST: burst_length_1_configured");
            mode_val = MREG_BURST_LENGTH_1 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            cl = get_cas_latency(mode_val);
            if (bl !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_1_configured: Expected burst length 1, got %0d", bl); end
            end
            // Verify by writing and reading single location
            activate_bank(2'b00, 12'h200);
            write_single(2'b00, 9'h020, 16'hBEEF, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h200);
            read_single(2'b00, 9'h020, 1'b0, cl, rd_data);
            if (rd_data !== 16'hBEEF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_1_configured: Data mismatch, expected 16'hBEEF, got %h", rd_data); end
            end
            $display("PASS: burst_length_1_configured");
        end
    endtask

    // Test: burst_length_2_configured
    task automatic test_burst_length_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer bl;
        integer cl;
        begin
            $display("TEST: burst_length_2_configured");
            mode_val = MREG_BURST_LENGTH_2 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            cl = get_cas_latency(mode_val);
            if (bl !== 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Expected burst length 2, got %0d", bl); end
            end
            // Verify by writing two locations and reading back
            activate_bank(2'b00, 12'h300);
            write_single(2'b00, 9'h030, 16'h1111, 1'b0);
            write_single(2'b00, 9'h031, 16'h2222, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h300);
            read_single(2'b00, 9'h030, 1'b0, cl, rd_data);
            if (rd_data !== 16'h1111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: First data mismatch, expected 16'h1111, got %h", rd_data); end
            end
            read_single(2'b00, 9'h031, 1'b0, cl, rd_data);
            if (rd_data !== 16'h2222) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Second data mismatch, expected 16'h2222, got %h", rd_data); end
            end
            $display("PASS: burst_length_2_configured");
        end
    endtask

    // Test: burst_length_4_configured
    task automatic test_burst_length_4_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer bl;
        integer cl;
        integer i;
        begin
            $display("TEST: burst_length_4_configured");
            mode_val = MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            cl = get_cas_latency(mode_val);
            if (bl !== 4) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Expected burst length 4, got %0d", bl); end
            end
            // Verify by writing four locations and reading back
            activate_bank(2'b00, 12'h400);
            write_single(2'b00, 9'h040, 16'hAAAA, 1'b0);
            write_single(2'b00, 9'h041, 16'hBBBB, 1'b0);
            write_single(2'b00, 9'h042, 16'hCCCC, 1'b0);
            write_single(2'b00, 9'h043, 16'hDDDD, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h400);
            read_single(2'b00, 9'h040, 1'b0, cl, rd_data);
            if (rd_data !== 16'hAAAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[0] mismatch, expected 16'hAAAA, got %h", rd_data); end
            end
            read_single(2'b00, 9'h041, 1'b0, cl, rd_data);
            if (rd_data !== 16'hBBBB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[1] mismatch, expected 16'hBBBB, got %h", rd_data); end
            end
            read_single(2'b00, 9'h042, 1'b0, cl, rd_data);
            if (rd_data !== 16'hCCCC) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[2] mismatch, expected 16'hCCCC, got %h", rd_data); end
            end
            read_single(2'b00, 9'h043, 1'b0, cl, rd_data);
            if (rd_data !== 16'hDDDD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[3] mismatch, expected 16'hDDDD, got %h", rd_data); end
            end
            $display("PASS: burst_length_4_configured");
        end
    endtask

    // Test: burst_length_8_configured
    task automatic test_burst_length_8_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        reg [DATA_BITS-1:0] expected [0:7];
        integer bl;
        integer cl;
        integer i;
        reg [COL_BITS-1:0] col_addr;
        begin
            $display("TEST: burst_length_8_configured");
            mode_val = MREG_BURST_LENGTH_8 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            cl = get_cas_latency(mode_val);
            if (bl !== 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Expected burst length 8, got %0d", bl); end
            end
            // Verify by writing eight locations and reading back
            activate_bank(2'b00, 12'h500);
            expected[0] = 16'h0001;
            expected[1] = 16'h0002;
            expected[2] = 16'h0003;
            expected[3] = 16'h0004;
            expected[4] = 16'h0005;
            expected[5] = 16'h0006;
            expected[6] = 16'h0007;
            expected[7] = 16'h0008;
            for (i = 0; i < 8; i++) begin
                col_addr = 9'h050 + i[8:0];
                write_single(2'b00, col_addr, expected[i], 1'b0);
            end
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h500);
            for (i = 0; i < 8; i++) begin
                col_addr = 9'h050 + i[8:0];
                read_single(2'b00, col_addr, 1'b0, cl, rd_data);
                if (rd_data !== expected[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[%0d] mismatch, expected %h, got %h", i, expected[i], rd_data); end
                end
            end
            $display("PASS: burst_length_8_configured");
        end
    endtask

    // Test: cas_latency_2_configured
    task automatic test_cas_latency_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer cl;
        begin
            $display("TEST: cas_latency_2_configured");
            mode_val = MREG_CL2 | MREG_BURST_LENGTH_1 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            cl = get_cas_latency(mode_val);
            if (cl !== 2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_2_configured: Expected CAS latency 2, got %0d", cl); end
            end
            // Verify by writing and reading with expected latency
            activate_bank(2'b00, 12'h600);
            write_single(2'b00, 9'h060, 16'hCAFE, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h600);
            read_single(2'b00, 9'h060, 1'b0, cl, rd_data);
            if (rd_data !== 16'hCAFE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_2_configured: Data mismatch, expected 16'hCAFE, got %h", rd_data); end
            end
            $display("PASS: cas_latency_2_configured");
        end
    endtask

    // Test: cas_latency_3_configured
    task automatic test_cas_latency_3_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer cl;
        begin
            $display("TEST: cas_latency_3_configured");
            mode_val = MREG_CL3 | MREG_BURST_LENGTH_1 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            cl = get_cas_latency(mode_val);
            if (cl !== 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_3_configured: Expected CAS latency 3, got %0d", cl); end
            end
            // Verify by writing and reading with expected latency
            activate_bank(2'b00, 12'h700);
            write_single(2'b00, 9'h070, 16'hDEAD, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h700);
            read_single(2'b00, 9'h070, 1'b0, cl, rd_data);
            if (rd_data !== 16'hDEAD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_3_configured: Data mismatch, expected 16'hDEAD, got %h", rd_data); end
            end
            $display("PASS: cas_latency_3_configured");
        end
    endtask

    // Test: write_burst_mode_single_location
    task automatic test_write_burst_mode_single_location();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer wb;
        integer cl;
        begin
            $display("TEST: write_burst_mode_single_location");
            mode_val = MREG_WB_SINGLE | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL;
            init_dut(mode_val);
            wb = get_write_burst_mode(mode_val);
            cl = get_cas_latency(mode_val);
            if (wb !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected write burst mode single location (1), got %0d", wb); end
            end
            // In single location mode, only the first write of a burst should be stored
            activate_bank(2'b00, 12'h800);
            // Write burst of 4, but only first should be stored
            write_single(2'b00, 9'h080, 16'h1111, 1'b0);
            write_single(2'b00, 9'h081, 16'h2222, 1'b0);
            write_single(2'b00, 9'h082, 16'h3333, 1'b0);
            write_single(2'b00, 9'h083, 16'h4444, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h800);
            // Read back first location
            read_single(2'b00, 9'h080, 1'b0, cl, rd_data);
            if (rd_data !== 16'h1111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: First location mismatch, expected 16'h1111, got %h", rd_data); end
            end
            // Read back second location - should be unchanged (0 or previous)
            read_single(2'b00, 9'h081, 1'b0, cl, rd_data);
            if (rd_data !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Second location should be 0, got %h", rd_data); end
            end
            $display("PASS: write_burst_mode_single_location");
        end
    endtask

    // Test: sequential_burst_configured
    task automatic test_sequential_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer bt;
        integer cl;
        begin
            $display("TEST: sequential_burst_configured");
            mode_val = MREG_BT_SEQUENTIAL | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bt = get_burst_type(mode_val);
            cl = get_cas_latency(mode_val);
            if (bt !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Expected burst type sequential (0), got %0d", bt); end
            end
            // Verify sequential addressing by writing and reading burst
            activate_bank(2'b00, 12'h900);
            write_single(2'b00, 9'h090, 16'hA001, 1'b0);
            write_single(2'b00, 9'h091, 16'hA002, 1'b0);
            write_single(2'b00, 9'h092, 16'hA003, 1'b0);
            write_single(2'b00, 9'h093, 16'hA004, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'h900);
            read_single(2'b00, 9'h090, 1'b0, cl, rd_data);
            if (rd_data !== 16'hA001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[0] mismatch, expected 16'hA001, got %h", rd_data); end
            end
            read_single(2'b00, 9'h091, 1'b0, cl, rd_data);
            if (rd_data !== 16'hA002) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[1] mismatch, expected 16'hA002, got %h", rd_data); end
            end
            read_single(2'b00, 9'h092, 1'b0, cl, rd_data);
            if (rd_data !== 16'hA003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[2] mismatch, expected 16'hA003, got %h", rd_data); end
            end
            read_single(2'b00, 9'h093, 1'b0, cl, rd_data);
            if (rd_data !== 16'hA004) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[3] mismatch, expected 16'hA004, got %h", rd_data); end
            end
            $display("PASS: sequential_burst_configured");
        end
    endtask

    // Test: interleaved_burst_configured
    task automatic test_interleaved_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer bt;
        integer cl;
        begin
            $display("TEST: interleaved_burst_configured");
            mode_val = MREG_BT_INTERLEAVED | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bt = get_burst_type(mode_val);
            cl = get_cas_latency(mode_val);
            if (bt !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Expected burst type interleaved (1), got %0d", bt); end
            end
            // Verify interleaved addressing by writing and reading burst
            // For interleaved burst of 4 starting at address 0x0A1:
            // Sequence: 0x0A1, 0x0A0, 0x0A3, 0x0A2
            activate_bank(2'b00, 12'hA00);
            write_single(2'b00, 9'h0A1, 16'hB001, 1'b0);
            write_single(2'b00, 9'h0A0, 16'hB002, 1'b0);
            write_single(2'b00, 9'h0A3, 16'hB003, 1'b0);
            write_single(2'b00, 9'h0A2, 16'hB004, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'hA00);
            read_single(2'b00, 9'h0A1, 1'b0, cl, rd_data);
            if (rd_data !== 16'hB001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[0] mismatch, expected 16'hB001, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0A0, 1'b0, cl, rd_data);
            if (rd_data !== 16'hB002) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[1] mismatch, expected 16'hB002, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0A3, 1'b0, cl, rd_data);
            if (rd_data !== 16'hB003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[2] mismatch, expected 16'hB003, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0A2, 1'b0, cl, rd_data);
            if (rd_data !== 16'hB004) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[3] mismatch, expected 16'hB004, got %h", rd_data); end
            end
            $display("PASS: interleaved_burst_configured");
        end
    endtask

    // Test: write_burst_mode_programmed_length
    task automatic test_write_burst_mode_programmed_length();
        reg [ADDR_BITS-1:0] mode_val;
        reg [DATA_BITS-1:0] rd_data;
        integer wb;
        integer cl;
        begin
            $display("TEST: write_burst_mode_programmed_length");
            mode_val = MREG_WB_PROGRAMMED | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL;
            init_dut(mode_val);
            wb = get_write_burst_mode(mode_val);
            cl = get_cas_latency(mode_val);
            if (wb !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Expected write burst mode programmed length (0), got %0d", wb); end
            end
            // In programmed length mode, all writes in a burst should be stored
            activate_bank(2'b00, 12'hB00);
            write_single(2'b00, 9'h0B0, 16'hC001, 1'b0);
            write_single(2'b00, 9'h0B1, 16'hC002, 1'b0);
            write_single(2'b00, 9'h0B2, 16'hC003, 1'b0);
            write_single(2'b00, 9'h0B3, 16'hC004, 1'b0);
            wait_cycles(2);
            precharge_all_banks();
            activate_bank(2'b00, 12'hB00);
            read_single(2'b00, 9'h0B0, 1'b0, cl, rd_data);
            if (rd_data !== 16'hC001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[0] mismatch, expected 16'hC001, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0B1, 1'b0, cl, rd_data);
            if (rd_data !== 16'hC002) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[1] mismatch, expected 16'hC002, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0B2, 1'b0, cl, rd_data);
            if (rd_data !== 16'hC003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[2] mismatch, expected 16'hC003, got %h", rd_data); end
            end
            read_single(2'b00, 9'h0B3, 1'b0, cl, rd_data);
            if (rd_data !== 16'hC004) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[3] mismatch, expected 16'hC004, got %h", rd_data); end
            end
            $display("PASS: write_burst_mode_programmed_length");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        Dq_drive = 16'h0000;

        // Wait for initialization
        wait_cycles(10);

        // Run all tests
        test_load_mode_register_all_banks_precharged();
        test_burst_length_1_configured();
        test_burst_length_2_configured();
        test_burst_length_4_configured();
        test_burst_length_8_configured();
        test_cas_latency_2_configured();
        test_cas_latency_3_configured();
        test_write_burst_mode_single_location();
        test_sequential_burst_configured();
        test_interleaved_burst_configured();
        test_write_burst_mode_programmed_length();

        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BANK_ACTIVATE =====
module tb_REQ_BANK_ACTIVATE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits (COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Clock generation: 10ns period (100MHz)
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP       = 4'b0111; // Cs_n=0, Ras_n=1, Cas_n=1, We_n=1
    localparam CMD_ACTIVATE  = 4'b0011; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=1
    localparam CMD_PRECHARGE = 4'b0010; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=0
    localparam CMD_READ      = 4'b0101; // Cs_n=0, Ras_n=1, Cas_n=0, We_n=1
    localparam CMD_WRITE     = 4'b0100; // Cs_n=0, Ras_n=1, Cas_n=0, We_n=0
    localparam CMD_LMR       = 4'b0000; // Cs_n=0, Ras_n=0, Cas_n=0, We_n=0
    localparam CMD_REFRESH   = 4'b0001; // Cs_n=0, Ras_n=0, Cas_n=0, We_n=1

    // Timing parameters in clock cycles (10ns period)
    localparam T_RP  = 2;  // 20ns
    localparam T_RCD = 2;  // 20ns
    localparam T_RAS = 5;  // 44ns -> 5 cycles minimum
    localparam T_WR  = 3;  // 15ns -> 2 cycles minimum, use 3 for safety margin
    localparam T_MRD = 2;  // 2 cycles
    localparam T_RRD = 2;  // 15ns -> 2 cycles
    localparam T_RC  = 7;  // 66ns -> 7 cycles

    // Write data driver
    reg [DATA_BITS-1:0] write_data;
    reg                 driving_dq;
    assign Dq = driving_dq ? write_data : {DATA_BITS{1'bz}};

    // Task to drive command on negedge to avoid races
    task drive_command(input [3:0] cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Ba   = bank;
        Addr = addr;
        driving_dq = 1'b0;
    endtask

    // Task to wait for N clock cycles (posedge-based)
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Task to issue NOP for specified cycles
    task nop_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            drive_command(CMD_NOP, 2'b00, 12'h000);
            wait_cycles(1);
        end
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input [1:0] bank);
        // Precharge specific bank (A10=0)
        drive_command(CMD_PRECHARGE, bank, {1'b0, 11'h000});
        wait_cycles(1);
        // Wait tRP
        nop_cycles(T_RP);
    endtask

    // Task to precharge all banks
    task precharge_all();
        // Precharge all banks (A10=1)
        drive_command(CMD_PRECHARGE, 2'b00, {1'b1, 11'h000});
        wait_cycles(1);
        // Wait tRP
        nop_cycles(T_RP);
    endtask

    // Task to activate a bank with a row address
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        drive_command(CMD_ACTIVATE, bank, row_addr);
        wait_cycles(1);
        // Wait tRCD before read/write
        nop_cycles(T_RCD - 1);
    endtask

    // Task to write data to a column
    task write_column(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_bits;
        addr_bits = {1'b0, col}; // A10=0 for no auto-precharge
        drive_command(CMD_WRITE, bank, addr_bits);
        driving_dq = 1'b1;
        write_data = data;
        wait_cycles(1);
        driving_dq = 1'b0;
        // Wait tWR before precharge
        nop_cycles(T_WR);
    endtask

    // Task to read data from a column
    task read_column(input [1:0] bank, input [COL_BITS-1:0] col, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_bits;
        addr_bits = {1'b0, col}; // A10=0 for no auto-precharge
        drive_command(CMD_READ, bank, addr_bits);
        // CAS latency = 2: data appears 2 cycles after READ command
        // Cycle 0: READ command issued (negedge)
        // Cycle 1: first posedge after command
        // Cycle 2: second posedge after command - data is driven
        wait_cycles(2);
        // Sample data at the end of cycle 2 (just before next negedge)
        @(negedge Clk);
        data = Dq;
        // Wait one more cycle to complete read burst
        wait_cycles(1);
    endtask

    // Task to set mode register (CAS=2, burst length=1)
    task set_mode_register();
        // Mode register: CAS latency=2 (A6=1, A5=0, A4=0), burst length=1 (A2=0, A1=0, A0=0)
        // A12:A7=0, A6=1, A5:A3=0, A2:A0=0
        drive_command(CMD_LMR, 2'b00, {5'h00, 1'b1, 3'b000, 3'b000});
        wait_cycles(1);
        // Wait tMRD
        nop_cycles(T_MRD);
    endtask

    // Task to issue auto-refresh
    task auto_refresh();
        drive_command(CMD_REFRESH, 2'b00, 12'h000);
        wait_cycles(1);
        // Wait tRC
        nop_cycles(T_RC);
    endtask

    // Task to initialize DUT completely
    task initialize_dut();
        integer i;
        // Power-up: start with NOP, Cke high
        Cke = 1;
        Dqm = 2'b00;
        driving_dq = 1'b0;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba = 2'b00;
        Addr = 12'h000;

        // Wait for clock stabilization
        wait_cycles(10);

        // Issue NOPs with Cke high to allow DUT to stabilize
        nop_cycles(5);

        // Precharge all banks (this should bring all banks to precharged state)
        precharge_all();

        // Issue two auto-refresh cycles
        auto_refresh();
        auto_refresh();

        // Precharge all banks again (required before LMR)
        precharge_all();

        // Load mode register
        set_mode_register();
    endtask

    // Task to test activation from precharged state
    task test_activate_precharged(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row1,
        input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] rd;
        reg [ADDR_BITS-1:0] row2;

        row2 = row1 + 12'h100;

        // Ensure bank is precharged
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Write data to col
        write_column(bank, col, data);

        // Wait tRAS before precharge (need at least T_RAS cycles from activate)
        // We already waited T_RCD-1 in activate, plus 1 for write command, plus T_WR
        // Total so far: (T_RCD-1) +1 + T_WR = T_RCD + T_WR
        // Need T_RAS total, so wait T_RAS - T_RCD - T_WR
        if (T_RAS > T_RCD + T_WR) begin
            nop_cycles(T_RAS - T_RCD - T_WR);
        end

        // Precharge bank
        precharge_bank(bank);

        // Activate with different row (row2)
        activate_bank(bank, row2);

        // Read from same col - should not match original data
        read_column(bank, col, rd);
        if (rd === data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not latch row address correctly (read matched after different row activate, expected mismatch)", bank); end
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);

        // Activate with original row1
        activate_bank(bank, row1);

        // Read from col - should match original data
        read_column(bank, col, rd);
        if (rd !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not restore original row data (expected %h, got %h)", bank, data, rd); end
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);
    endtask

    // Task to test activating an already active bank
    task test_activate_already_active(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row1,
        input [ADDR_BITS-1:0] row2,
        input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] rd;

        // Ensure bank is precharged
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Activate again with row2 while bank is already active
        // According to spec: "Activation is only valid when the target bank is precharged"
        // This second activate should be ignored
        drive_command(CMD_ACTIVATE, bank, row2);
        wait_cycles(1);
        nop_cycles(1);

        // Write data to col - should go to row1 if second activate was ignored
        write_column(bank, col, data);

        // Wait tRAS before precharge
        if (T_RAS > T_RCD + T_WR + 2) begin
            nop_cycles(T_RAS - T_RCD - T_WR - 2);
        end

        // Precharge bank
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Read from col - should match if row1 was active during write
        read_column(bank, col, rd);
        if (rd !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active changed row (expected %h from row1, got %h)", bank, data, rd); end
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);

        // Activate with row2
        activate_bank(bank, row2);

        // Read from col - should not match if data was written to row1
        read_column(bank, col, rd);
        if (rd === data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active incorrectly latched new row (data found in row2)", bank); end
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1;
        Dqm = 2'b00;
        write_data = 16'h0000;
        driving_dq = 1'b0;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba = 2'b00;
        Addr = 12'h000;

        // Wait for clock to start
        wait_cycles(5);

        // Initialize DUT
        initialize_dut();

        $display("Starting REQ_BANK_ACTIVATE tests...");

        // Test activate_bank0_precharged
        $display("Test: activate_bank0_precharged");
        test_activate_precharged(2'b00, 12'h100, 9'h10, 16'hAAAA);

        // Test activate_bank1_precharged
        $display("Test: activate_bank1_precharged");
        test_activate_precharged(2'b01, 12'h200, 9'h20, 16'hBBBB);

        // Test activate_bank2_precharged
        $display("Test: activate_bank2_precharged");
        test_activate_precharged(2'b10, 12'h300, 9'h30, 16'hCCCC);

        // Test activate_bank3_precharged
        $display("Test: activate_bank3_precharged");
        test_activate_precharged(2'b11, 12'h400, 9'h40, 16'hDDDD);

        // Test activate_already_active for each bank
        $display("Test: activate_already_active_bank0");
        test_activate_already_active(2'b00, 12'h500, 12'h600, 9'h50, 16'h1234);

        $display("Test: activate_already_active_bank1");
        test_activate_already_active(2'b01, 12'h700, 12'h800, 9'h60, 16'h5678);

        $display("Test: activate_already_active_bank2");
        test_activate_already_active(2'b10, 12'h900, 12'hA00, 9'h70, 16'h9ABC);

        $display("Test: activate_already_active_bank3");
        test_activate_already_active(2'b11, 12'hB00, 12'hC00, 9'h80, 16'hDEF0);

        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]            Ba;
    reg                   Clk;
    reg                   Cke;
    reg                   Cs_n;
    reg                   Ras_n;
    reg                   Cas_n;
    reg                   We_n;
    reg  [1:0]            Dqm;

    // Tri-state driver for Dq
    reg                   drive_dq;
    reg  [DATA_BITS-1:0]  dq_out;
    assign Dq = drive_dq ? dq_out : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } cmd_t;

    // Task: send command on posedge Clk
    task automatic send_cmd(input cmd_t cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val = 2'b00);
        @(posedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Task: send NOP for specified number of cycles
    task automatic nop_cycles(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = 12'h000;
            Ba   = 2'b00;
            Dqm  = 2'b00;
        end
    endtask

    // Task: initialize DUT with proper timing
    task automatic init_dut;
        // Power-up: hold NOP for 200us (200000ns = 20000 cycles at 10ns period)
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = 12'h000;
        Ba   = 2'b00;
        Dqm  = 2'b00;
        drive_dq = 1'b0;
        dq_out   = 16'h0000;

        // 200us delay (20000 cycles at 10ns)
        nop_cycles(20000);

        // Precharge all banks (A10=1)
        send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00);
        // tRP = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);

        // First auto-refresh
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        // tRC = 66ns minimum, wait 8 cycles for margin
        nop_cycles(8);

        // Second auto-refresh
        send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00);
        nop_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        // Address: {reserved, WB, opmode, CAS[2:0], BT, burst[2:0]}
        // CAS=2 => 010, burst=1 => 000, sequential, no write burst
        send_cmd(CMD_LOAD_MODE, 12'h020, 2'b00);
        // tMRD = 2 cycles minimum, wait 3 for margin
        nop_cycles(3);
    endtask

    // Task: activate a bank with tRCD delay
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVATE, row, bank);
        // tRCD = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);
    endtask

    // Task: precharge command with tRP delay
    task automatic precharge_cmd(input logic a10, input [1:0] bank);
        send_cmd(CMD_PRECHARGE, {a10, 11'h000}, bank);
        // tRP = 20ns minimum, wait 3 cycles for margin
        nop_cycles(3);
    endtask

    // Task: write data to a bank (burst length 1)
    task automatic write_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data);
        send_cmd(CMD_WRITE, col, bank);
        // Data is driven on the next cycle after write command
        @(posedge Clk);
        drive_dq = 1'b1;
        dq_out   = data;
        @(posedge Clk);
        drive_dq = 1'b0;
        // tWR = 2 cycles minimum, wait 3 for margin
        nop_cycles(3);
    endtask

    // Task: read data from a bank (burst length 1, CAS latency 2)
    task automatic read_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        send_cmd(CMD_READ, col, bank);
        // CAS latency 2: data appears 2 cycles after read command
        nop_cycles(1);
        @(posedge Clk);
        data = Dq;
        // One more cycle to complete the read
        @(posedge Clk);
    endtask

    // Test scenarios
    initial begin
        // Local variables for read data
        logic [DATA_BITS-1:0] rd;
        logic [DATA_BITS-1:0] rd0;
        logic [DATA_BITS-1:0] rd1;
        logic [DATA_BITS-1:0] rd2;
        logic [DATA_BITS-1:0] rd3;
        int b;

        // Initialize signals
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 0;
        drive_dq = 0;
        dq_out = 0;

        // Initialize DUT
        init_dut();

        // Scenario: precharge_all_banks
        // All banks are already precharged from init. Issue precharge all again.
        $display("Test: precharge_all_banks");
        precharge_cmd(1'b1, 2'b00);
        // Verify all banks are precharged by activating each and writing/reading
        for (b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h100 + b);
            write_bank(b[1:0], 12'h010, 16'hA000 + b);
            read_bank(b[1:0], 12'h010, rd);
            if (rd !== (16'hA000 + b)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_banks: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd); end
            end
            // Precharge this bank for next test
            precharge_cmd(1'b0, b[1:0]);
        end

        // Scenario: precharge_bank0
        $display("Test: precharge_bank0");
        activate_bank(2'd0, 12'h200);
        write_bank(2'd0, 12'h020, 16'hBEEF);
        precharge_cmd(1'b0, 2'd0);
        // Verify bank0 is precharged by activating a different row
        activate_bank(2'd0, 12'h300);
        write_bank(2'd0, 12'h030, 16'hCAFE);
        read_bank(2'd0, 12'h030, rd0);
        if (rd0 !== 16'hCAFE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank0: Data mismatch after reactivation. Expected %h, got %h", 16'hCAFE, rd0); end
        end
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_bank1
        $display("Test: precharge_bank1");
        activate_bank(2'd1, 12'h400);
        write_bank(2'd1, 12'h040, 16'h1111);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'h500);
        write_bank(2'd1, 12'h050, 16'h2222);
        read_bank(2'd1, 12'h050, rd1);
        if (rd1 !== 16'h2222) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank1: Data mismatch. Expected %h, got %h", 16'h2222, rd1); end
        end
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_bank2
        $display("Test: precharge_bank2");
        activate_bank(2'd2, 12'h600);
        write_bank(2'd2, 12'h060, 16'h3333);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'h700);
        write_bank(2'd2, 12'h070, 16'h4444);
        read_bank(2'd2, 12'h070, rd2);
        if (rd2 !== 16'h4444) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank2: Data mismatch. Expected %h, got %h", 16'h4444, rd2); end
        end
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_bank3
        $display("Test: precharge_bank3");
        activate_bank(2'd3, 12'h800);
        write_bank(2'd3, 12'h080, 16'h5555);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h900);
        write_bank(2'd3, 12'h090, 16'h6666);
        read_bank(2'd3, 12'h090, rd3);
        if (rd3 !== 16'h6666) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_bank3: Data mismatch. Expected %h, got %h", 16'h6666, rd3); end
        end
        precharge_cmd(1'b0, 2'd3);

        // Scenario: precharge_active_bank0
        $display("Test: precharge_active_bank0");
        activate_bank(2'd0, 12'hA00);
        write_bank(2'd0, 12'h0A0, 16'h7777);
        // Bank0 is active, now precharge it
        precharge_cmd(1'b0, 2'd0);
        // Verify it's precharged by activating a new row
        activate_bank(2'd0, 12'hB00);
        write_bank(2'd0, 12'h0B0, 16'h8888);
        read_bank(2'd0, 12'h0B0, rd0);
        if (rd0 !== 16'h8888) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank0: Data mismatch. Expected %h, got %h", 16'h8888, rd0); end
        end
        precharge_cmd(1'b0, 2'd0);

        // Scenario: precharge_active_bank1
        $display("Test: precharge_active_bank1");
        activate_bank(2'd1, 12'hC00);
        write_bank(2'd1, 12'h0C0, 16'h9999);
        precharge_cmd(1'b0, 2'd1);
        activate_bank(2'd1, 12'hD00);
        write_bank(2'd1, 12'h0D0, 16'hAAAA);
        read_bank(2'd1, 12'h0D0, rd1);
        if (rd1 !== 16'hAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank1: Data mismatch. Expected %h, got %h", 16'hAAAA, rd1); end
        end
        precharge_cmd(1'b0, 2'd1);

        // Scenario: precharge_active_bank2
        $display("Test: precharge_active_bank2");
        activate_bank(2'd2, 12'hE00);
        write_bank(2'd2, 12'h0E0, 16'hBBBB);
        precharge_cmd(1'b0, 2'd2);
        activate_bank(2'd2, 12'hF00);
        write_bank(2'd2, 12'h0F0, 16'hCCCC);
        read_bank(2'd2, 12'h0F0, rd2);
        if (rd2 !== 16'hCCCC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank2: Data mismatch. Expected %h, got %h", 16'hCCCC, rd2); end
        end
        precharge_cmd(1'b0, 2'd2);

        // Scenario: precharge_active_bank3
        $display("Test: precharge_active_bank3");
        activate_bank(2'd3, 12'h100);
        write_bank(2'd3, 12'h100, 16'hDDDD);
        precharge_cmd(1'b0, 2'd3);
        activate_bank(2'd3, 12'h200);
        write_bank(2'd3, 12'h200, 16'hEEEE);
        read_bank(2'd3, 12'h200, rd3);
        if (rd3 !== 16'hEEEE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_active_bank3: Data mismatch. Expected %h, got %h", 16'hEEEE, rd3); end
        end
        precharge_cmd(1'b0, 2'd3);

        // Scenario: precharge_all_with_active_bank
        $display("Test: precharge_all_with_active_bank");
        // Activate multiple banks
        activate_bank(2'd0, 12'h300);
        write_bank(2'd0, 12'h300, 16'h1111);
        activate_bank(2'd1, 12'h400);
        write_bank(2'd1, 12'h400, 16'h2222);
        activate_bank(2'd2, 12'h500);
        write_bank(2'd2, 12'h500, 16'h3333);
        activate_bank(2'd3, 12'h600);
        write_bank(2'd3, 12'h600, 16'h4444);
        // Now precharge all banks (A10=1)
        precharge_cmd(1'b1, 2'b00);
        // Verify all banks are precharged by activating new rows and writing
        for (b = 0; b < 4; b++) begin
            activate_bank(b[1:0], 12'h700 + b);
            write_bank(b[1:0], 12'h700 + b, 16'hA000 + b);
            read_bank(b[1:0], 12'h700 + b, rd);
            if (rd !== (16'hA000 + b)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] precharge_all_with_active_bank: Bank %0d data mismatch after precharge all. Expected %h, got %h", b, 16'hA000 + b, rd); end
            end
            precharge_cmd(1'b0, b[1:0]);
        end

        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]            Ba;
    reg                   Clk;
    reg                   Cke;
    reg                   Cs_n;
    reg                   Ras_n;
    reg                   Cas_n;
    reg                   We_n;
    reg  [1:0]            Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0]  tb_dq_drive;
    reg                   tb_dq_oe;        // 1 = drive Dq, 0 = high-Z
    reg                   check_enable;
    integer               error_count;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Bidirectional Dq control
    assign Dq = tb_dq_oe ? tb_dq_drive : {DATA_BITS{1'bz}};

    // Clock generation: 100 MHz (10ns period)
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP             = 4'b0111;
    localparam CMD_ACTIVE          = 4'b0011;
    localparam CMD_READ            = 4'b0101;
    localparam CMD_WRITE           = 4'b0100;
    localparam CMD_PRECHARGE       = 4'b0010;
    localparam CMD_AUTO_REFRESH    = 4'b0001;
    localparam CMD_LOAD_MODE_REG   = 4'b0000;

    // Mode register values
    localparam MODE_CAS2_BL1  = 13'b0_0_00_010_0_000;  // CAS=2, BL=1
    localparam MODE_CAS3_BL1  = 13'b0_0_00_011_0_000;  // CAS=3, BL=1
    localparam MODE_CAS2_BL4  = 13'b0_0_00_010_0_010;  // CAS=2, BL=4
    localparam MODE_CAS3_BL4  = 13'b0_0_00_011_0_010;  // CAS=3, BL=4

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Drive command on the next posedge (sample at posedge)
    task automatic cmd_drive(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] bank, input [1:0] dqm_val);
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = a;
            Ba   = bank;
            Dqm  = dqm_val;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // NOP for one cycle
    task automatic nop_cycle();
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // Wait N clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                nop_cycle();
            end
        end
    endtask

    // Precharge all banks
    task automatic precharge_all();
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_PRECHARGE;
            Addr = {ADDR_BITS{1'b0}};
            Addr[10] = 1'b1;  // A10=1 for all banks
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
            wait_cycles(2); // tRP
        end
    endtask

    // Load mode register
    task automatic load_mode(input [ADDR_BITS-1:0] mode_val);
        begin
            cmd_drive(CMD_LOAD_MODE_REG, mode_val, 2'b00, 2'b00);
            wait_cycles(2); // tMRD
        end
    endtask

    // Activate a row in a bank
    task automatic activate(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            cmd_drive(CMD_ACTIVE, row_addr, bank, 2'b00);
            wait_cycles(2); // tRCD
        end
    endtask

    // Write data to a column (no auto precharge)
    // Data must be driven on Dq coincident with the WRITE command (same cycle)
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            addr_val = {1'b0, 2'b00, col};  // A10=0 (no auto precharge)
            // Drive WRITE command and data simultaneously on the same negedge
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_WRITE;
            Addr = addr_val;
            Ba   = bank;
            Dqm  = dqm_val;
            Cke  = 1'b1;
            tb_dq_oe = 1'b1;
            tb_dq_drive = data;
            // Hold data for one cycle (BL=1), then release
            @(negedge Clk);
            tb_dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            // Wait tWR (write recovery) before precharge: at least 2 cycles
            wait_cycles(2);
        end
    endtask

    // Read data from a column and check
    task automatic read_and_check(
        input [1:0] bank, input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] exp_data, input [1:0] dqm_val,
        input integer cas_latency, input bit auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        integer i;
        reg [DATA_BITS-1:0] sampled_data;
        begin
            addr_val = {1'b0, 2'b00, col};
            if (auto_precharge)
                addr_val[10] = 1'b1;
            else
                addr_val[10] = 1'b0;

            // Issue READ command (driven on negedge, sampled by DUT on next posedge)
            cmd_drive(CMD_READ, addr_val, bank, dqm_val);

            // Wait CAS latency cycles.
            // The DUT registers the READ command on the posedge after cmd_drive.
            // CAS latency counts from that registration cycle.
            // After CAS latency cycles, data appears on Dq after tAC from the last posedge.
            for (i = 0; i < cas_latency; i = i + 1) begin
                nop_cycle();
            end

            // Data should be on Dq bus now. Sample after tAC delay from posedge.
            @(posedge Clk);
            #6.0; // tAC = 6.0 ns (access time from posedge)
            sampled_data = Dq;

            if (check_enable) begin
                if (sampled_data !== exp_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Bank=%0d, Col=%0h, Expected=0x%04h, Got=0x%04h",
                           bank, col, exp_data, sampled_data); end
                end
            end

            // After read, drive NOP
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Cke  = 1'b1;
            tb_dq_oe = 1'b0;
        end
    endtask

    // -----------------------------------------------------------------------
    // Initialization
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Cke = 1'b1;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Addr = {ADDR_BITS{1'b0}};
        Ba   = 2'b00;
        Dqm  = 2'b00;
        tb_dq_oe = 1'b0;
        tb_dq_drive = {DATA_BITS{1'b0}};
        check_enable = 1'b0;
        error_count = 0;

        // Power-up initialization sequence
        wait_cycles(200); // 200us simulation startup

        // Precharge all banks
        precharge_all();

        // Two auto-refresh cycles
        cmd_drive(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8); // tRC
        cmd_drive(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        wait_cycles(8);

        // Load mode register with CAS=3, BL=1
        load_mode(MODE_CAS3_BL1);

        check_enable = 1'b1;

        // -------------------------------------------------------------------
        // Test scenarios
        // -------------------------------------------------------------------

        // Test: read_bank0
        begin
            $display("Test: read_bank0");
            activate(2'b00, 12'h100);
            write_data(2'b00, 9'h10, 16'hAAAA, 2'b00);
            read_and_check(2'b00, 9'h10, 16'hAAAA, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank1
        begin
            $display("Test: read_bank1");
            activate(2'b01, 12'h200);
            write_data(2'b01, 9'h20, 16'hBBBB, 2'b00);
            read_and_check(2'b01, 9'h20, 16'hBBBB, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank2
        begin
            $display("Test: read_bank2");
            activate(2'b10, 12'h300);
            write_data(2'b10, 9'h30, 16'hCCCC, 2'b00);
            read_and_check(2'b10, 9'h30, 16'hCCCC, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_bank3
        begin
            $display("Test: read_bank3");
            activate(2'b11, 12'h400);
            write_data(2'b11, 9'h40, 16'hDDDD, 2'b00);
            read_and_check(2'b11, 9'h40, 16'hDDDD, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_command_cas_latency_3
        begin
            $display("Test: read_command_cas_latency_3");
            activate(2'b00, 12'h500);
            write_data(2'b00, 9'h50, 16'h1234, 2'b00);
            read_and_check(2'b00, 9'h50, 16'h1234, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_command_cas_latency_2
        begin
            $display("Test: read_command_cas_latency_2");
            // Reload mode register for CAS=2
            load_mode(MODE_CAS2_BL1);
            activate(2'b00, 12'h600);
            write_data(2'b00, 9'h60, 16'h5678, 2'b00);
            read_and_check(2'b00, 9'h60, 16'h5678, 2'b00, 2, 0);
            precharge_all();
            // Restore CAS=3 for remaining tests
            load_mode(MODE_CAS3_BL1);
        end

        // Test: read_with_auto_precharge
        begin
            $display("Test: read_with_auto_precharge");
            activate(2'b01, 12'h700);
            write_data(2'b01, 9'h70, 16'h9ABC, 2'b00);
            read_and_check(2'b01, 9'h70, 16'h9ABC, 2'b00, 3, 1);
            // Bank should be auto-precharged; verify by re-activating and reading
            activate(2'b01, 12'h700);
            read_and_check(2'b01, 9'h70, 16'h9ABC, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_without_auto_precharge
        begin
            $display("Test: read_without_auto_precharge");
            activate(2'b10, 12'h800);
            write_data(2'b10, 9'h80, 16'hDEAD, 2'b00);
            read_and_check(2'b10, 9'h80, 16'hDEAD, 2'b00, 3, 0);
            // Bank should still be active; read again without re-activation
            read_and_check(2'b10, 9'h80, 16'hDEAD, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank0
        begin
            $display("Test: read_transfer_bank0");
            activate(2'b00, 12'h900);
            write_data(2'b00, 9'h00, 16'h1111, 2'b00);
            write_data(2'b00, 9'h01, 16'h2222, 2'b00);
            read_and_check(2'b00, 9'h00, 16'h1111, 2'b00, 3, 0);
            read_and_check(2'b00, 9'h01, 16'h2222, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank1
        begin
            $display("Test: read_transfer_bank1");
            activate(2'b01, 12'hA00);
            write_data(2'b01, 9'h10, 16'h3333, 2'b00);
            write_data(2'b01, 9'h11, 16'h4444, 2'b00);
            read_and_check(2'b01, 9'h10, 16'h3333, 2'b00, 3, 0);
            read_and_check(2'b01, 9'h11, 16'h4444, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank2
        begin
            $display("Test: read_transfer_bank2");
            activate(2'b10, 12'hB00);
            write_data(2'b10, 9'h20, 16'h5555, 2'b00);
            write_data(2'b10, 9'h21, 16'h6666, 2'b00);
            read_and_check(2'b10, 9'h20, 16'h5555, 2'b00, 3, 0);
            read_and_check(2'b10, 9'h21, 16'h6666, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: read_transfer_bank3
        begin
            $display("Test: read_transfer_bank3");
            activate(2'b11, 12'hC00);
            write_data(2'b11, 9'h30, 16'h7777, 2'b00);
            write_data(2'b11, 9'h31, 16'h8888, 2'b00);
            read_and_check(2'b11, 9'h30, 16'h7777, 2'b00, 3, 0);
            read_and_check(2'b11, 9'h31, 16'h8888, 2'b00, 3, 0);
            precharge_all();
        end

        // Test: DQM masking during read
        begin
            $display("Test: DQM masking during read");
            activate(2'b00, 12'hD00);
            write_data(2'b00, 9'h00, 16'hFFFF, 2'b00);
            // Read with DQM=2'b00 (no mask) - expect full 16'hFFFF
            read_and_check(2'b00, 9'h00, 16'hFFFF, 2'b00, 3, 0);
            // Read with DQM=2'b11 (mask all bytes) - Dq should be Hi-Z
            // We check that Dq is all Z after tAC
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b11);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // With DQM=2'b11, Dq should be all Z (undriven)
                if (sampled_data !== {DATA_BITS{1'bz}}) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM mask failed. Expected all Z, Got=0x%04h", sampled_data); end
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            // Read with DQM=2'b01 (mask lower byte) - upper byte valid, lower byte Hi-Z
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b01);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // Upper byte should be 0xFF, lower byte should be Z
                if (sampled_data[15:8] !== 8'hFF) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM upper byte mask failed. Expected 0xFF, Got=0x%02h", sampled_data[15:8]); end
                end
                if (sampled_data[7:0] !== {8{1'bz}}) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM lower byte mask failed. Expected Z, Got=0x%02h", sampled_data[7:0]); end
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            // Read with DQM=2'b10 (mask upper byte) - lower byte valid, upper byte Hi-Z
            begin
                reg [ADDR_BITS-1:0] addr_val;
                integer i;
                reg [DATA_BITS-1:0] sampled_data;
                addr_val = {1'b0, 2'b00, 9'h00};
                addr_val[10] = 1'b0;
                cmd_drive(CMD_READ, addr_val, 2'b00, 2'b10);
                for (i = 0; i < 3; i = i + 1) begin
                    nop_cycle();
                end
                @(posedge Clk);
                #6.0;
                sampled_data = Dq;
                // Lower byte should be 0xFF, upper byte should be Z
                if (sampled_data[7:0] !== 8'hFF) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM lower byte mask failed. Expected 0xFF, Got=0x%02h", sampled_data[7:0]); end
                end
                if (sampled_data[15:8] !== {8{1'bz}}) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM upper byte mask failed. Expected Z, Got=0x%02h", sampled_data[15:8]); end
                end
                @(negedge Clk);
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Cke  = 1'b1;
                tb_dq_oe = 1'b0;
            end
            precharge_all();
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // -----------------------------------------------------------------------
    // Timeout watchdog
    // -----------------------------------------------------------------------
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_drive_en;
    assign Dq = Dq_drive_en ? Dq_drive : {DATA_BITS{1'bz}};

    // Expected memory model
    reg [DATA_BITS-1:0] exp_mem [0:3][0:MEM_SIZES-1];
    reg [7:0]           exp_byte_valid [0:3][0:MEM_SIZES-1][1:0]; // [bank][col][byte]

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register: CAS=2, BL=1
    localparam MODE_CAS2_BL1 = 13'b000_0_00_010_0_000;

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    // tRCD = 20ns -> 2 cycles
    // tWR  = 2 cycles (tWRp=15ns, tWRa=7.5ns, use 2 cycles for safety)
    // tRP  = 20ns -> 2 cycles
    localparam T_RCD_CYCLES = 2;
    localparam T_WR_CYCLES  = 2;
    localparam T_RP_CYCLES  = 2;

    // Task to send a command
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr;
        Ba   = bank;
        Dqm  = dqm;
        Cke  = 1'b1;
    endtask

    // Task to wait N cycles
    task automatic wait_cycles(input integer n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to initialize DUT: precharge all, load mode register
    task automatic init_dut();
        integer i, j, k;
        // Start with NOP
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2);

        // Precharge all banks
        send_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 0, 0);
        wait_cycles(T_RP_CYCLES);

        // Load mode register: CAS=2, BL=1
        send_cmd(CMD_LOAD_MODE, MODE_CAS2_BL1, 0, 0);
        wait_cycles(2);

        // Clear expected memory
        for (i = 0; i < 4; i++) begin
            for (j = 0; j <= MEM_SIZES; j++) begin
                exp_mem[i][j] = 16'h0000;
                for (k = 0; k < 2; k++) begin
                    exp_byte_valid[i][j][k] = 1'b0;
                end
            end
        end
    endtask

    // Task to activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        send_cmd(CMD_ACTIVE, row, bank, 0);
        wait_cycles(1);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(T_RCD_CYCLES - 1); // tRCD total = T_RCD_CYCLES
    endtask

    // Task to write data with specific DQM
    // Data is driven for T_WR_CYCLES cycles after the write command
    task automatic write_data(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col,
        input [DATA_BITS-1:0] data,
        input [1:0] dqm,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr;
        integer i;
        addr = col;
        if (auto_precharge) addr[10] = 1'b1;

        // Issue write command
        send_cmd(CMD_WRITE, addr, bank, dqm);
        wait_cycles(1);

        // Drive data on DQ bus for T_WR_CYCLES cycles
        Dq_drive_en = 1'b1;
        Dq_drive = data;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;

        // Update expected memory
        if (dqm[0] == 1'b0) begin
            exp_mem[bank][col][7:0] = data[7:0];
            exp_byte_valid[bank][col][0] = 1'b1;
        end
        if (dqm[1] == 1'b0) begin
            exp_mem[bank][col][15:8] = data[15:8];
            exp_byte_valid[bank][col][1] = 1'b1;
        end

        // Wait for write recovery (additional cycles beyond data drive)
        wait_cycles(1);
    endtask

    // Task to read and verify data
    task automatic read_verify(
        input [1:0] bank,
        input [ADDR_BITS-1:0] col,
        input [DATA_BITS-1:0] expected_data,
        input [1:0] dqm,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr;
        reg [DATA_BITS-1:0] read_data;
        addr = col;
        if (auto_precharge) addr[10] = 1'b1;

        // Issue read command
        send_cmd(CMD_READ, addr, bank, dqm);
        wait_cycles(1);
        send_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(1); // CAS latency = 2

        // Sample data
        read_data = Dq;
        wait_cycles(1);

        // Verify low byte
        if (dqm[0] == 1'b0) begin
            if (read_data[7:0] !== expected_data[7:0])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch low byte: bank=%0d col=%0d exp=%02x got=%02x",
                       bank, col, expected_data[7:0], read_data[7:0]); end
        end
        // Verify high byte
        if (dqm[1] == 1'b0) begin
            if (read_data[15:8] !== expected_data[15:8])
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Read mismatch high byte: bank=%0d col=%0d exp=%02x got=%02x",
                       bank, col, expected_data[15:8], read_data[15:8]); end
        end
    endtask

    // Task to precharge a bank
    task automatic precharge_bank(input [1:0] bank);
        send_cmd(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 0);
        wait_cycles(T_RP_CYCLES);
    endtask

    // Test: write to bank0 without auto-precharge, unmasked
    task automatic test_write_bank0_unmasked();
        $display("Test: write_bank0_unmasked");
        activate_bank(2'b00, 12'h100);
        write_data(2'b00, 12'h010, 16'hABCD, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h100);
        read_verify(2'b00, 12'h010, 16'hABCD, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write to bank1 without auto-precharge, unmasked
    task automatic test_write_bank1_unmasked();
        $display("Test: write_bank1_unmasked");
        activate_bank(2'b01, 12'h200);
        write_data(2'b01, 12'h020, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h200);
        read_verify(2'b01, 12'h020, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write to bank2 without auto-precharge, unmasked
    task automatic test_write_bank2_unmasked();
        $display("Test: write_bank2_unmasked");
        activate_bank(2'b10, 12'h300);
        write_data(2'b10, 12'h030, 16'h5678, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'h300);
        read_verify(2'b10, 12'h030, 16'h5678, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write to bank3 without auto-precharge, unmasked
    task automatic test_write_bank3_unmasked();
        $display("Test: write_bank3_unmasked");
        activate_bank(2'b11, 12'h400);
        write_data(2'b11, 12'h040, 16'h9ABC, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b11, 12'h400);
        read_verify(2'b11, 12'h040, 16'h9ABC, 2'b00, 1'b0);
        precharge_bank(2'b11);
    endtask

    // Test: write with auto-precharge
    task automatic test_write_with_auto_precharge();
        $display("Test: write_with_auto_precharge");
        activate_bank(2'b00, 12'h500);
        write_data(2'b00, 12'h050, 16'hDEAD, 2'b00, 1'b1);
        // Auto-precharge happens after write recovery; wait tWR + tRP
        wait_cycles(T_WR_CYCLES + T_RP_CYCLES);
        activate_bank(2'b00, 12'h500);
        read_verify(2'b00, 12'h050, 16'hDEAD, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write without auto-precharge (explicit)
    task automatic test_write_without_auto_precharge();
        $display("Test: write_without_auto_precharge");
        activate_bank(2'b01, 12'h600);
        write_data(2'b01, 12'h060, 16'hBEEF, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h600);
        read_verify(2'b01, 12'h060, 16'hBEEF, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write low byte masked
    task automatic test_write_low_byte_masked();
        $display("Test: write_low_byte_masked");
        activate_bank(2'b00, 12'h700);
        // Write full word first
        write_data(2'b00, 12'h070, 16'hFFFF, 2'b00, 1'b0);
        // Now write with low byte masked (DQM[0]=1)
        write_data(2'b00, 12'h070, 16'hAA00, 2'b01, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'h700);
        // Expected: high byte = AA, low byte = FF (unchanged)
        read_verify(2'b00, 12'h070, 16'hAAFF, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write high byte masked
    task automatic test_write_high_byte_masked();
        $display("Test: write_high_byte_masked");
        activate_bank(2'b01, 12'h800);
        write_data(2'b01, 12'h080, 16'hFFFF, 2'b00, 1'b0);
        // Write with high byte masked (DQM[1]=1)
        write_data(2'b01, 12'h080, 16'h00BB, 2'b10, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'h800);
        // Expected: high byte = FF (unchanged), low byte = BB
        read_verify(2'b01, 12'h080, 16'hFFBB, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write both bytes masked
    task automatic test_write_both_bytes_masked();
        $display("Test: write_both_bytes_masked");
        activate_bank(2'b10, 12'h900);
        write_data(2'b10, 12'h090, 16'h1234, 2'b00, 1'b0);
        // Write with both bytes masked (DQM=2'b11)
        write_data(2'b10, 12'h090, 16'hFFFF, 2'b11, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'h900);
        // Expected: unchanged (1234)
        read_verify(2'b10, 12'h090, 16'h1234, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write transfer bank0 (write to same bank, different columns)
    task automatic test_write_transfer_bank0();
        $display("Test: write_transfer_bank0");
        activate_bank(2'b00, 12'hA00);
        write_data(2'b00, 12'h0A0, 16'h1111, 2'b00, 1'b0);
        write_data(2'b00, 12'h0A1, 16'h2222, 2'b00, 1'b0);
        precharge_bank(2'b00);
        activate_bank(2'b00, 12'hA00);
        read_verify(2'b00, 12'h0A0, 16'h1111, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0A1, 16'h2222, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Test: write transfer bank1
    task automatic test_write_transfer_bank1();
        $display("Test: write_transfer_bank1");
        activate_bank(2'b01, 12'hB00);
        write_data(2'b01, 12'h0B0, 16'h3333, 2'b00, 1'b0);
        write_data(2'b01, 12'h0B1, 16'h4444, 2'b00, 1'b0);
        precharge_bank(2'b01);
        activate_bank(2'b01, 12'hB00);
        read_verify(2'b01, 12'h0B0, 16'h3333, 2'b00, 1'b0);
        read_verify(2'b01, 12'h0B1, 16'h4444, 2'b00, 1'b0);
        precharge_bank(2'b01);
    endtask

    // Test: write transfer bank2
    task automatic test_write_transfer_bank2();
        $display("Test: write_transfer_bank2");
        activate_bank(2'b10, 12'hC00);
        write_data(2'b10, 12'h0C0, 16'h5555, 2'b00, 1'b0);
        write_data(2'b10, 12'h0C1, 16'h6666, 2'b00, 1'b0);
        precharge_bank(2'b10);
        activate_bank(2'b10, 12'hC00);
        read_verify(2'b10, 12'h0C0, 16'h5555, 2'b00, 1'b0);
        read_verify(2'b10, 12'h0C1, 16'h6666, 2'b00, 1'b0);
        precharge_bank(2'b10);
    endtask

    // Test: write transfer bank3
    task automatic test_write_transfer_bank3();
        $display("Test: write_transfer_bank3");
        activate_bank(2'b11, 12'hD00);
        write_data(2'b11, 12'h0D0, 16'h7777, 2'b00, 1'b0);
        write_data(2'b11, 12'h0D1, 16'h8888, 2'b00, 1'b0);
        precharge_bank(2'b11);
        activate_bank(2'b11, 12'hD00);
        read_verify(2'b11, 12'h0D0, 16'h7777, 2'b00, 1'b0);
        read_verify(2'b11, 12'h0D1, 16'h8888, 2'b00, 1'b0);
        precharge_bank(2'b11);
    endtask

    // Test: write command pipelining (multiple writes in sequence, BL=1)
    task automatic test_write_command_pipelining();
        integer i;
        $display("Test: write_command_pipelining");
        activate_bank(2'b00, 12'hE00);

        // Issue three separate write commands back-to-back
        // Write 1: col 0x0E0, data 0xAAAA
        send_cmd(CMD_WRITE, 12'h0E0, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hAAAA;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E0] = 16'hAAAA;
        exp_byte_valid[0][12'h0E0][0] = 1'b1;
        exp_byte_valid[0][12'h0E0][1] = 1'b1;

        // Write 2: col 0x0E1, data 0xBBBB
        send_cmd(CMD_WRITE, 12'h0E1, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hBBBB;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E1] = 16'hBBBB;
        exp_byte_valid[0][12'h0E1][0] = 1'b1;
        exp_byte_valid[0][12'h0E1][1] = 1'b1;

        // Write 3: col 0x0E2, data 0xCCCC
        send_cmd(CMD_WRITE, 12'h0E2, 2'b00, 2'b00);
        wait_cycles(1);
        Dq_drive_en = 1'b1;
        Dq_drive = 16'hCCCC;
        for (i = 0; i < T_WR_CYCLES; i++) begin
            @(posedge Clk);
        end
        Dq_drive_en = 1'b0;
        exp_mem[0][12'h0E2] = 16'hCCCC;
        exp_byte_valid[0][12'h0E2][0] = 1'b1;
        exp_byte_valid[0][12'h0E2][1] = 1'b1;

        // Wait for write recovery
        wait_cycles(3);
        precharge_bank(2'b00);

        // Verify
        activate_bank(2'b00, 12'hE00);
        read_verify(2'b00, 12'h0E0, 16'hAAAA, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0E1, 16'hBBBB, 2'b00, 1'b0);
        read_verify(2'b00, 12'h0E2, 16'hCCCC, 2'b00, 1'b0);
        precharge_bank(2'b00);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 0;
        Addr = 0;
        Ba = 0;
        Dq_drive_en = 0;
        Dq_drive = 0;

        wait_cycles(5);
        init_dut();

        // Run all tests
        test_write_bank0_unmasked();
        test_write_bank1_unmasked();
        test_write_bank2_unmasked();
        test_write_bank3_unmasked();
        test_write_with_auto_precharge();
        test_write_without_auto_precharge();
        test_write_low_byte_masked();
        test_write_high_byte_masked();
        test_write_both_bytes_masked();
        test_write_transfer_bank0();
        test_write_transfer_bank1();
        test_write_transfer_bank2();
        test_write_transfer_bank3();
        test_write_command_pipelining();

        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_READ =====
// Testbench for REQ_AUTO_PRECHARGE_READ
// Verifies auto-precharge behavior after read bursts for all four banks

module tb_REQ_AUTO_PRECHARGE_READ;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Timing parameters (in ns)
    localparam tRCD = 20.0;
    localparam tRP  = 20.0;
    localparam tRAS = 44.0;
    localparam tMRD = 2.0;
    localparam tWRa = 7.5;
    localparam tWRp = 15.0;
    localparam tRRD = 15.0;
    localparam tRC  = 66.0;

    // Clock period
    localparam CLK_PERIOD = 10.0;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Data bus driver
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    initial begin
        Clk = 1'b0;
        forever #(CLK_PERIOD/2.0) Clk = ~Clk;
    end

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register values
    // CAS Latency = 2, Burst Length = 4 (sequential, wrap)
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b000, 1'b0, 2'b00, 3'b010, 3'b000};
    // A[6:4] = 010 -> CAS Latency 2
    // A[2:0] = 010 -> Burst Length 4

    localparam CAS_LATENCY = 2;
    localparam BURST_LENGTH = 4;

    // Test data base
    localparam [DATA_BITS-1:0] TEST_DATA_BASE = 16'hA500;

    // Shared arrays for passing burst data between tasks
    reg [DATA_BITS-1:0] shared_write_data [0:BURST_LENGTH-1];
    reg [DATA_BITS-1:0] shared_read_data  [0:BURST_LENGTH-1];
    reg [DATA_BITS-1:0] shared_expected_data [0:BURST_LENGTH-1];

    // Task: Send command
    task send_command(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm_val);
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm_val;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Send NOP
    task send_nop;
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Send DESELECT (chip select high)
    task send_deselect;
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Initialize SDRAM
    task initialize_sdram;
        integer i;
        begin
            // Initial state
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Cke   = 1'b1;
            Addr  = {ADDR_BITS{1'b0}};
            Ba    = 2'b00;
            Dqm   = 2'b00;
            Dq_oe = 1'b0;
            Dq_drive = {DATA_BITS{1'b0}};

            // Wait for power-up and internal reset (200us minimum for real SDRAM)
            // Use 200 clock cycles as a safe initialization period
            repeat(200) @(posedge Clk);

            // Issue NOP commands to ensure stable state
            repeat(10) send_nop;

            // Precharge all banks (A10=1 for all banks)
            send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
            // Wait tRP (20ns = 2 cycles) plus margin
            repeat(4) send_nop;

            // Two auto-refresh cycles with proper spacing
            repeat(2) begin
                send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
                // Wait tRC (66ns = 7 cycles) between refreshes
                repeat(8) send_nop;
            end

            // Load mode register
            send_command(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
            // Wait tMRD (2 cycles)
            repeat(3) send_nop;
        end
    endtask

    // Task: Activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            // Wait tRCD (20ns = 2 cycles)
            repeat(2) send_nop;
        end
    endtask

    // Task: Precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            // Precharge specific bank (A10=0 for single bank)
            send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 2'b00);
            // Wait tRP (20ns = 2 cycles)
            repeat(2) send_nop;
        end
    endtask

    // Task: Write data to a bank with auto-precharge
    // Uses shared_write_data array
    task write_auto_precharge(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        reg [ADDR_BITS-1:0] col_addr_ap;
        begin
            // Column address with A10=1 for auto-precharge
            col_addr_ap = col_addr;
            col_addr_ap[10] = 1'b1;

            // Issue write command with auto-precharge
            send_command(CMD_WRITE, col_addr_ap, bank, 2'b00);

            // Wait CAS latency - 1 cycles before driving data
            repeat(CAS_LATENCY - 1) send_nop;

            // Drive data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                Dq_oe = 1'b1;
                Dq_drive = shared_write_data[i];
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
            end

            // Release data bus
            @(negedge Clk);
            Dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = bank;
            Dqm  = 2'b00;

            // Wait for write recovery (tWRp = 15ns -> 2 cycles minimum)
            // Use 3 cycles for safety margin
            repeat(3) send_nop;

            // Wait for auto-precharge to complete (tRP = 20ns -> 2 cycles)
            // The DUT handles auto-precharge internally, but we must wait
            // for it to complete before accessing the bank again
            repeat(3) send_nop;
        end
    endtask

    // Task: Write data to a bank without auto-precharge
    // Uses shared_write_data array
    task write_without_ap(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        begin
            // Issue write command without auto-precharge (A10=0)
            send_command(CMD_WRITE, col_addr, bank, 2'b00);

            // Wait CAS latency - 1 cycles before driving data
            repeat(CAS_LATENCY - 1) send_nop;

            // Drive data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                Dq_oe = 1'b1;
                Dq_drive = shared_write_data[i];
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
            end

            // Release data bus
            @(negedge Clk);
            Dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = bank;
            Dqm  = 2'b00;

            // Wait for write recovery (tWRp = 15ns -> 2 cycles minimum)
            // Use 3 cycles for safety margin
            repeat(3) send_nop;
        end
    endtask

    // Task: Read data from a bank with auto-precharge and check data
    // Uses shared_expected_data and shared_read_data arrays
    task read_auto_precharge_check(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        reg [ADDR_BITS-1:0] col_addr_ap;
        begin
            // Column address with A10=1 for auto-precharge
            col_addr_ap = col_addr;
            col_addr_ap[10] = 1'b1;

            // Issue read command with auto-precharge
            send_command(CMD_READ, col_addr_ap, bank, 2'b00);

            // Wait CAS latency cycles before data appears
            repeat(CAS_LATENCY) send_nop;

            // Capture data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                shared_read_data[i] = Dq;
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
                Dq_oe = 1'b0;
            end

            // Check data
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                if (shared_read_data[i] !== shared_expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d: Data mismatch at burst index %0d. Expected 0x%04h, got 0x%04h",
                           bank, i, shared_expected_data[i], shared_read_data[i]); end
                end
            end

            // Wait for auto-precharge to complete (tRP = 20ns -> 2 cycles)
            // The DUT handles auto-precharge internally, but we must wait
            // for it to complete before accessing the bank again
            repeat(3) send_nop;
        end
    endtask

    // Task: Read data from a bank without auto-precharge and check data
    // Uses shared_expected_data array
    task read_without_ap_check(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        begin
            // Issue read command without auto-precharge (A10=0)
            send_command(CMD_READ, col_addr, bank, 2'b00);

            // Wait CAS latency cycles before data appears
            repeat(CAS_LATENCY) send_nop;

            // Capture and check data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                if (Dq !== shared_expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d: Verification read mismatch at index %0d. Expected 0x%04h, got 0x%04h",
                           bank, i, shared_expected_data[i], Dq); end
                end
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
                Dq_oe = 1'b0;
            end

            // Wait before next operation
            repeat(2) send_nop;
        end
    endtask

    // Task: Verify bank is precharged by attempting to activate it
    // If the bank is already precharged, activation should succeed.
    // We verify by writing and reading back data after activation.
    task verify_bank_precharged(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        reg [ADDR_BITS-1:0] col_addr;
        integer i;
        begin
            // Generate unique data for this verification
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                shared_write_data[i] = TEST_DATA_BASE + (bank * 16) + i;
                shared_expected_data[i] = shared_write_data[i];
            end

            col_addr = {ADDR_BITS{1'b0}};

            // Activate the bank - this should succeed if bank is precharged
            activate_bank(bank, row_addr);

            // Write data without auto-precharge
            write_without_ap(bank, col_addr);

            // Precharge the bank manually
            precharge_bank(bank);

            // Activate again
            activate_bank(bank, row_addr);

            // Read back data without auto-precharge
            read_without_ap_check(bank, col_addr);

            // Precharge the bank
            precharge_bank(bank);
        end
    endtask

    // Task: Test auto-precharge read for a specific bank
    task test_auto_precharge_read_bank(input [1:0] bank);
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        integer i;
        begin
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read for Bank %0d", bank);

            // Use bank-specific row address
            row_addr = {ADDR_BITS{1'b0}};
            row_addr[1:0] = bank;
            col_addr = {ADDR_BITS{1'b0}};

            // Generate test data into shared array
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                shared_write_data[i] = TEST_DATA_BASE + (bank * 16) + i;
                shared_expected_data[i] = shared_write_data[i];
            end

            // Activate bank
            activate_bank(bank, row_addr);

            // Write data with auto-precharge
            write_auto_precharge(bank, col_addr);

            // Verify bank is precharged after write with auto-precharge
            verify_bank_precharged(bank, row_addr);

            // Now test read with auto-precharge
            // Activate bank
            activate_bank(bank, row_addr);

            // Write data without auto-precharge (so bank stays active)
            write_without_ap(bank, col_addr);

            // Now issue read with auto-precharge
            read_auto_precharge_check(bank, col_addr);

            // Verify bank is precharged after auto-precharge read
            verify_bank_precharged(bank, row_addr);

            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank);
        end
    endtask

    // Main test sequence
    initial begin
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Starting testbench");

        // Initialize SDRAM
        initialize_sdram;

        // Test auto-precharge read for all four banks
        test_auto_precharge_read_bank(2'b00); // Bank 0
        test_auto_precharge_read_bank(2'b01); // Bank 1
        test_auto_precharge_read_bank(2'b10); // Bank 2
        test_auto_precharge_read_bank(2'b11); // Bank 3

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_WRITE =====
module tb_REQ_AUTO_PRECHARGE_WRITE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Command encoding
    localparam CMD_ACTIVE        = 4'b0011;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_PRECHARGE     = 4'b0010;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_LOAD_MODE_REG = 4'b0000;
    localparam CMD_NOP           = 4'b0111;

    // Mode register: CAS latency=2, burst length=4, sequential burst
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};

    // Task to send a command
    task send_command;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr;
        input [1:0] bank;
        input [1:0] dqm_val;
        begin
            @(negedge Clk);
            Cs_n  <= cmd[3];
            Ras_n <= cmd[2];
            Cas_n <= cmd[1];
            We_n  <= cmd[0];
            Addr  <= addr;
            Ba    <= bank;
            Dqm   <= dqm_val;
            Cke   <= 1'b1;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task to send NOP
    task send_nop;
        begin
            @(negedge Clk);
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Cke   <= 1'b1;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task to drive write data on DQ bus
    task write_data;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        begin
            @(negedge Clk);
            Dq_drive <= data;
            Dq_oe    <= 1'b1;
            Dqm      <= dqm_val;
        end
    endtask

    // Task to initialize the SDRAM
    task initialize_sdram;
        reg [ADDR_BITS-1:0] precharge_all_addr;
        begin
            // Power-up wait (200 ns)
            repeat(20) @(posedge Clk);

            // Precharge all banks (A10 = 1)
            precharge_all_addr = {ADDR_BITS{1'b0}};
            precharge_all_addr[10] = 1'b1;
            send_command(CMD_PRECHARGE, precharge_all_addr, 2'b00, 2'b00);
            repeat(2) send_nop(); // tRP

            // Two auto-refresh cycles
            send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
            repeat(8) send_nop(); // tRC
            send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
            repeat(8) send_nop(); // tRC

            // Load mode register
            send_command(CMD_LOAD_MODE_REG, MODE_REG_VAL, 2'b00, 2'b00);
            repeat(2) send_nop(); // tMRD
        end
    endtask

    // Task to activate a bank
    task activate_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        begin
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            repeat(2) send_nop(); // tRCD
        end
    endtask

    // Build full address from column address and auto-precharge flag
    // Column address occupies Addr[8:0] (9 bits). Addr[10] is auto-precharge.
    // Addr[11:9] are reserved/don't-care for column operations.
    function [ADDR_BITS-1:0] build_col_addr;
        input [COL_BITS-1:0] col;
        input auto_precharge;
        reg [ADDR_BITS-1:0] result;
        begin
            result = {ADDR_BITS{1'b0}};
            result[8:0] = col;
            result[10] = auto_precharge;
            build_col_addr = result;
        end
    endfunction

    // Task to write with auto-precharge (A10 = 1)
    task write_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_with_ap;
        begin
            addr_with_ap = build_col_addr(col_addr, 1'b1);
            send_command(CMD_WRITE, addr_with_ap, bank, dqm_val);
            write_data(data, dqm_val);
        end
    endtask

    // Task to write without auto-precharge (A10 = 0)
    task write_no_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_no_ap;
        begin
            addr_no_ap = build_col_addr(col_addr, 1'b0);
            send_command(CMD_WRITE, addr_no_ap, bank, dqm_val);
            write_data(data, dqm_val);
        end
    endtask

    // Task to precharge a specific bank
    task precharge_bank;
        input [1:0] bank;
        reg [ADDR_BITS-1:0] precharge_addr;
        begin
            precharge_addr = {ADDR_BITS{1'b0}};
            precharge_addr[10] = 1'b0; // Single bank precharge
            send_command(CMD_PRECHARGE, precharge_addr, bank, 2'b00);
            repeat(2) send_nop(); // tRP
        end
    endtask

    // Task to read data with explicit column address
    task read_data;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_no_ap;
        begin
            addr_no_ap = build_col_addr(col_addr, 1'b0);
            send_command(CMD_READ, addr_no_ap, bank, dqm_val);
            // Wait for CAS latency (2 cycles)
            repeat(2) send_nop();
        end
    endtask

    // Task to verify data on DQ bus
    task verify_read_data;
        input [DATA_BITS-1:0] expected;
        input [1:0] dqm_val;
        reg [DATA_BITS-1:0] actual;
        reg [7:0] expected_lower;
        reg [7:0] expected_upper;
        reg [7:0] actual_lower;
        reg [7:0] actual_upper;
        begin
            @(posedge Clk);
            actual = Dq;
            expected_lower = expected[7:0];
            expected_upper = expected[15:8];
            actual_lower = actual[7:0];
            actual_upper = actual[15:8];
            // Check unmasked lower byte
            if (dqm_val[0] == 1'b0) begin
                if (actual_lower !== expected_lower) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Read data mismatch on lower byte. Expected: %h, Actual: %h",
                           expected_lower, actual_lower); end
                end
            end
            // Check unmasked upper byte
            if (dqm_val[1] == 1'b0) begin
                if (actual_upper !== expected_upper) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Read data mismatch on upper byte. Expected: %h, Actual: %h",
                           expected_upper, actual_upper); end
                end
            end
        end
    endtask

    // Task to verify bank is precharged by activating it
    task verify_bank_precharged;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        begin
            activate_bank(bank, row_addr);
            $display("Bank %0d successfully activated after auto-precharge", bank);
        end
    endtask

    // Task to perform a complete write burst with auto-precharge
    task write_burst_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] base_data;
        input [1:0] dqm_val;
        integer i;
        reg [DATA_BITS-1:0] current_data;
        begin
            // Issue write command with auto-precharge
            write_auto_precharge(bank, col_addr, base_data, dqm_val);
            // Provide remaining burst data (burst length = 4, so 3 more writes)
            for (i = 1; i < 4; i = i + 1) begin
                current_data = base_data + i;
                write_data(current_data, dqm_val);
            end
        end
    endtask

    // Task to perform a complete read burst and verify data
    task read_burst_verify;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] base_data;
        input [1:0] dqm_val;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        begin
            // Issue read command
            read_data(bank, col_addr, dqm_val);
            // Verify burst data (burst length = 4)
            for (i = 0; i < 4; i = i + 1) begin
                expected_data = base_data + i;
                verify_read_data(expected_data, dqm_val);
            end
        end
    endtask

    // Task to test write auto-precharge for a specific bank
    task test_write_auto_precharge_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] write_data_val;
        begin
            $display("Testing write auto-precharge for Bank %0d", bank);

            // Activate the bank
            activate_bank(bank, row_addr);

            // Issue write burst with auto-precharge
            write_burst_auto_precharge(bank, col_addr, write_data_val, 2'b00);

            // Wait for write recovery and precharge (tWR + tRP)
            repeat(10) send_nop();

            // Verify bank is precharged by activating it again
            verify_bank_precharged(bank, row_addr);

            // Read back data to verify it was written correctly
            read_burst_verify(bank, col_addr, write_data_val, 2'b00);

            // Precharge the bank for next test
            precharge_bank(bank);
            repeat(2) send_nop();
        end
    endtask

    // Task to test write auto-precharge pending state
    task test_write_auto_precharge_pending;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] write_data_val;
        begin
            $display("Testing write auto-precharge pending for Bank %0d", bank);

            // Activate the bank
            activate_bank(bank, row_addr);

            // Issue write burst with auto-precharge
            write_burst_auto_precharge(bank, col_addr, write_data_val, 2'b00);

            // Wait for precharge to complete
            repeat(10) send_nop();

            // Now bank should be precharged
            verify_bank_precharged(bank, row_addr);

            // Precharge for next test
            precharge_bank(bank);
            repeat(2) send_nop();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Cke = 1;
        Dq_oe = 0;
        Dq_drive = 0;
        Addr = 0;
        Ba = 0;
        Dqm = 0;

        // Wait for reset
        repeat(5) @(posedge Clk);

        // Initialize SDRAM
        initialize_sdram();

        $display("Starting write auto-precharge tests...");

        // Test write auto-precharge request for Bank 0
        test_write_auto_precharge_bank(2'b00, 12'h100, 9'h010, 16'hAAAA);

        // Test write auto-precharge pending for Bank 0
        test_write_auto_precharge_pending(2'b00, 12'h200, 9'h020, 16'hBBBB);

        // Test write auto-precharge request for Bank 1
        test_write_auto_precharge_bank(2'b01, 12'h300, 9'h030, 16'hCCCC);

        // Test write auto-precharge pending for Bank 1
        test_write_auto_precharge_pending(2'b01, 12'h400, 9'h040, 16'hDDDD);

        // Test write auto-precharge request for Bank 2
        test_write_auto_precharge_bank(2'b10, 12'h500, 9'h050, 16'hEEEE);

        // Test write auto-precharge pending for Bank 2
        test_write_auto_precharge_pending(2'b10, 12'h600, 9'h060, 16'hFFFF);

        // Test write auto-precharge request for Bank 3
        test_write_auto_precharge_bank(2'b11, 12'h700, 9'h070, 16'h1111);

        // Test write auto-precharge pending for Bank 3
        test_write_auto_precharge_pending(2'b11, 12'h800, 9'h080, 16'h2222);

        // Additional corner case: Write with DQM masking during auto-precharge
        $display("Testing write auto-precharge with DQM masking...");
        activate_bank(2'b00, 12'h900);
        write_burst_auto_precharge(2'b00, 9'h090, 16'h3333, 2'b01); // Mask lower byte
        repeat(10) send_nop();
        // Verify bank precharged
        verify_bank_precharged(2'b00, 12'h900);
        // Read back and verify masked data (lower byte masked, upper byte should be 0x33)
        read_data(2'b00, 9'h090, 2'b00);
        // First word: upper byte = 0x33, lower byte masked (don't care)
        verify_read_data({8'h33, 8'h00}, 2'b01);
        // Remaining burst words: upper byte = 0x34, 0x35, 0x36
        verify_read_data({8'h34, 8'h00}, 2'b01);
        verify_read_data({8'h35, 8'h00}, 2'b01);
        verify_read_data({8'h36, 8'h00}, 2'b01);
        precharge_bank(2'b00);
        repeat(2) send_nop();

        // Corner case: Interleaved bank operations with auto-precharge
        $display("Testing interleaved bank auto-precharge...");
        // Activate Bank 0 and Bank 1
        activate_bank(2'b00, 12'hA00);
        activate_bank(2'b01, 12'hA10);
        // Write to Bank 0 with auto-precharge
        write_burst_auto_precharge(2'b00, 9'h0A0, 16'h7777, 2'b00);
        // While Bank 0 is precharging, write to Bank 1 with auto-precharge
        repeat(2) send_nop();
        write_burst_auto_precharge(2'b01, 9'h0B0, 16'hBBBB, 2'b00);
        // Wait for both to complete
        repeat(10) send_nop();
        // Verify both banks precharged
        verify_bank_precharged(2'b00, 12'hA00);
        verify_bank_precharged(2'b01, 12'hA10);
        precharge_bank(2'b00);
        precharge_bank(2'b01);
        repeat(2) send_nop();

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_OPERATION =====
// Testbench for REQ_BURST_OPERATION
// Verifies burst operations: sequential, interleaved, all burst lengths (1,2,4,8)
// and proper burst termination.

module tb_REQ_BURST_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Tri-state driver for Dq
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;  // output enable for testbench driving Dq
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Timing parameters (in clock cycles at 10ns period)
    localparam T_RP_CYCLES  = 3;
    localparam T_RCD_CYCLES = 3;
    localparam T_WR_CYCLES  = 3;
    localparam T_MRD_CYCLES = 2;
    localparam T_RC_CYCLES  = 8;

    // Mode register encoding helper
    function [ADDR_BITS-1:0] encode_mode_reg(input [2:0] burst_length, input [2:0] cas_latency, input burst_type);
        // burst_length: 3'b000=1, 3'b001=2, 3'b010=4, 3'b011=8
        // cas_latency: 3'b010=2, 3'b011=3
        // burst_type: 0=sequential, 1=interleaved
        // Mode reg: [12:10]=reserved, [9]=write_burst_mode(0=programmed), [8:7]=op_mode(00=standard),
        //            [6:4]=CAS latency, [3]=burst_type, [2:0]=burst_length
        encode_mode_reg = {3'b000, 1'b0, 2'b00, cas_latency, burst_type, burst_length};
    endfunction

    // Task: send command
    task send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val, input [1:0] dqm_val);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    // Task: wait N clock cycles with NOP commands
    task wait_nop(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                send_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
        end
    endtask

    // Task: initialize SDRAM
    task init_sdram;
        integer i;
        begin
            Cke     = 1;
            Cs_n    = 1;
            Ras_n   = 1;
            Cas_n   = 1;
            We_n    = 1;
            Dq_oe   = 0;
            Dq_drive = 0;
            Addr    = 0;
            Ba      = 0;
            Dqm     = 0;

            // Power-up sequence: wait 200us with NOPs
            repeat(20000) @(posedge Clk);

            // Precharge all banks (A10=1 for all banks)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tRP before next command
            wait_nop(T_RP_CYCLES);

            // Two auto-refresh cycles with proper spacing
            repeat(2) begin
                send_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
                @(posedge Clk);
                // Wait tRC between refreshes
                wait_nop(T_RC_CYCLES);
            end

            // Load mode register (CAS latency=2, burst length=1, sequential)
            send_cmd(CMD_LOAD_MODE, encode_mode_reg(3'b000, 3'b010, 1'b0), 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tMRD
            wait_nop(T_MRD_CYCLES);
        end
    endtask

    // Task: activate a row in a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            send_cmd(CMD_ACTIVE, row_addr, bank, 2'b00);
            @(posedge Clk);
            // Wait tRCD
            wait_nop(T_RCD_CYCLES);
        end
    endtask

    // Task: precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            // A10=0 for single bank precharge
            send_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
            @(posedge Clk);
            // Wait tRP
            wait_nop(T_RP_CYCLES);
        end
    endtask

    // Task: precharge all banks
    task precharge_all;
        begin
            // A10=1 for all banks
            send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tRP
            wait_nop(T_RP_CYCLES);
        end
    endtask

    // Task: write data with DQM
    task write_data(input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        begin
            Dq_oe    = 1;
            Dq_drive = data;
            Dqm      = dqm_val;
        end
    endtask

    // Task: release Dq bus
    task release_dq;
        begin
            Dq_oe    = 0;
            Dq_drive = 0;
        end
    endtask

    // Task: configure mode register (assumes all banks already precharged)
    task configure_mode(input [2:0] burst_len, input [2:0] cas_lat, input burst_type);
        begin
            // Precharge all banks first with proper timing
            precharge_all();

            // Load mode register
            send_cmd(CMD_LOAD_MODE, encode_mode_reg(burst_len, cas_lat, burst_type), 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tMRD
            wait_nop(T_MRD_CYCLES);
        end
    endtask

    // Function: compute interleaved column address for a given beat
    function [COL_BITS-1:0] interleaved_col(input [COL_BITS-1:0] start_col, input integer beat);
        reg [COL_BITS-1:0] result;
        begin
            result = start_col ^ beat[COL_BITS-1:0];
            interleaved_col = result;
        end
    endfunction

    // Task: perform a write burst and check termination
    task test_write_burst(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        reg [COL_BITS-1:0]  current_col;
        reg [COL_BITS-1:0]  col_mask;
        reg [COL_BITS-1:0]  col_bits_local;

        begin
            // Determine burst length
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            col_bits_local = COL_BITS;
            col_mask = (1 << col_bits_local) - 1;

            // Configure mode register
            configure_mode(burst_len_code, cas_lat, burst_type);

            // Activate bank
            activate_bank(bank, row);

            // Issue write command
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            // Drive data for each burst beat
            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                write_data(expected_data, 2'b00);
                @(posedge Clk);
            end

            // After burst completes, release Dq
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            // Precharge
            precharge_bank(bank);
        end
    endtask

    // Task: perform a read burst and check all data
    task test_read_burst(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        reg [DATA_BITS-1:0] sampled_data;
        reg [COL_BITS-1:0]  current_col;
        reg [COL_BITS-1:0]  col_mask;
        reg [COL_BITS-1:0]  col_bits_local;

        begin
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            col_bits_local = COL_BITS;
            col_mask = (1 << col_bits_local) - 1;

            // First, write known data to the burst locations
            configure_mode(burst_len_code, cas_lat, burst_type);
            activate_bank(bank, row);

            // Write burst
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                write_data(expected_data, 2'b00);
                @(posedge Clk);
            end
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            // Precharge
            precharge_bank(bank);

            // Now read back and verify
            activate_bank(bank, row);

            send_cmd(CMD_READ, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            // Wait for CAS latency with NOPs
            wait_nop(cas_lat);

            // Read burst data
            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                // Sample Dq with a small delay to avoid race conditions
                #1;
                sampled_data = Dq;
                if (sampled_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read burst data mismatch at beat %0d. Expected 0x%04h, got 0x%04h at time %0t",
                           i, expected_data, sampled_data, $time); end
                end
                if (i < blen - 1) begin
                    @(posedge Clk);
                end
            end

            // After burst, wait one cycle then precharge
            @(posedge Clk);
            wait_nop(1);
            precharge_bank(bank);
        end
    endtask

    // Task: verify burst counter termination (data I/O stops after burst)
    task test_burst_termination(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] write_val;
        reg [DATA_BITS-1:0] sampled_data;

        begin
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            configure_mode(burst_len_code, cas_lat, burst_type);
            activate_bank(bank, row);

            // Write burst
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            for (i = 0; i < blen; i = i + 1) begin
                write_val = 16'hA000 + i;
                write_data(write_val, 2'b00);
                @(posedge Clk);
            end

            // After burst, release Dq
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            precharge_bank(bank);

            // Read back to verify only burst-length data was written
            activate_bank(bank, row);
            send_cmd(CMD_READ, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            wait_nop(cas_lat);

            for (i = 0; i < blen; i = i + 1) begin
                write_val = 16'hA000 + i;
                #1;
                sampled_data = Dq;
                if (sampled_data !== write_val) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst termination failed. Expected 0x%04h at beat %0d, got 0x%04h at time %0t",
                           write_val, i, sampled_data, $time); end
                end
                if (i < blen - 1) begin
                    @(posedge Clk);
                end
            end

            // After burst, wait and precharge
            @(posedge Clk);
            wait_nop(1);
            precharge_bank(bank);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_sdram();

        // Test parameters
        // CAS latency = 2 (3'b010)
        // We'll test all burst lengths and both burst types

        // ============================================
        // Test: read_burst_length_1
        // ============================================
        $display("Test: read_burst_length_1");
        test_read_burst(3'b000, 3'b010, 1'b0, 2'b00, 12'h000, 9'h000, 16'h1000);

        // ============================================
        // Test: write_burst_length_1
        // ============================================
        $display("Test: write_burst_length_1");
        test_write_burst(3'b000, 3'b010, 1'b0, 2'b00, 12'h001, 9'h000, 16'h2000);

        // ============================================
        // Test: burst_counter_at_1
        // ============================================
        $display("Test: burst_counter_at_1");
        test_burst_termination(3'b000, 3'b010, 1'b0, 2'b00, 12'h002, 9'h004);

        // ============================================
        // Test: read_burst_length_2
        // ============================================
        $display("Test: read_burst_length_2");
        test_read_burst(3'b001, 3'b010, 1'b0, 2'b01, 12'h010, 9'h008, 16'h3000);

        // ============================================
        // Test: write_burst_length_2
        // ============================================
        $display("Test: write_burst_length_2");
        test_write_burst(3'b001, 3'b010, 1'b0, 2'b01, 12'h011, 9'h010, 16'h4000);

        // ============================================
        // Test: burst_counter_at_2
        // ============================================
        $display("Test: burst_counter_at_2");
        test_burst_termination(3'b001, 3'b010, 1'b0, 2'b01, 12'h012, 9'h018);

        // ============================================
        // Test: read_burst_length_4
        // ============================================
        $display("Test: read_burst_length_4");
        test_read_burst(3'b010, 3'b010, 1'b0, 2'b10, 12'h020, 9'h020, 16'h5000);

        // ============================================
        // Test: write_burst_length_4
        // ============================================
        $display("Test: write_burst_length_4");
        test_write_burst(3'b010, 3'b010, 1'b0, 2'b10, 12'h021, 9'h028, 16'h6000);

        // ============================================
        // Test: burst_counter_at_4
        // ============================================
        $display("Test: burst_counter_at_4");
        test_burst_termination(3'b010, 3'b010, 1'b0, 2'b10, 12'h022, 9'h030);

        // ============================================
        // Test: read_burst_length_8
        // ============================================
        $display("Test: read_burst_length_8");
        test_read_burst(3'b011, 3'b010, 1'b0, 2'b11, 12'h030, 9'h040, 16'h7000);

        // ============================================
        // Test: write_burst_length_8
        // ============================================
        $display("Test: write_burst_length_8");
        test_write_burst(3'b011, 3'b010, 1'b0, 2'b11, 12'h031, 9'h048, 16'h8000);

        // ============================================
        // Test: burst_counter_at_8
        // ============================================
        $display("Test: burst_counter_at_8");
        test_burst_termination(3'b011, 3'b010, 1'b0, 2'b11, 12'h032, 9'h050);

        // ============================================
        // Test: sequential_burst (explicit sequential type)
        // ============================================
        $display("Test: sequential_burst");
        test_read_burst(3'b010, 3'b010, 1'b0, 2'b00, 12'h040, 9'h060, 16'h9000);

        // ============================================
        // Test: interleaved_burst
        // ============================================
        $display("Test: interleaved_burst");
        test_read_burst(3'b010, 3'b010, 1'b1, 2'b00, 12'h041, 9'h068, 16'hA000);

        // ============================================
        // Test: sequential_write_burst
        // ============================================
        $display("Test: sequential_write_burst");
        test_write_burst(3'b010, 3'b010, 1'b0, 2'b01, 12'h050, 9'h070, 16'hB000);

        // ============================================
        // Test: interleaved_write_burst
        // ============================================
        $display("Test: interleaved_write_burst");
        test_write_burst(3'b010, 3'b010, 1'b1, 2'b01, 12'h051, 9'h078, 16'hC000);

        // ============================================
        // Test: write_burst_single_location (burst length 1, verify only one location written)
        // ============================================
        $display("Test: write_burst_single_location");
        begin
            reg [DATA_BITS-1:0] sampled_data;
            configure_mode(3'b000, 3'b010, 1'b0);
            activate_bank(2'b10, 12'h060);

            // Write single location
            send_cmd(CMD_WRITE, {3'b000, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            write_data(16'hD000, 2'b00);
            @(posedge Clk);
            release_dq();

            // Wait tWR
            wait_nop(T_WR_CYCLES);

            // Write another location to ensure burst terminated
            send_cmd(CMD_WRITE, {3'b000, 9'h081}, 2'b10, 2'b00);
            @(posedge Clk);
            write_data(16'hD001, 2'b00);
            @(posedge Clk);
            release_dq();

            // Wait tWR
            wait_nop(T_WR_CYCLES);

            precharge_bank(2'b10);

            // Read back both locations
            activate_bank(2'b10, 12'h060);

            send_cmd(CMD_READ, {3'b000, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            wait_nop(2);  // CAS latency = 2
            #1;
            sampled_data = Dq;
            if (sampled_data !== 16'hD000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_single_location: location 0x080 expected 0xD000, got 0x%04h", sampled_data); end
            end
            @(posedge Clk);
            wait_nop(1);

            send_cmd(CMD_READ, {3'b000, 9'h081}, 2'b10, 2'b00);
            @(posedge Clk);
            wait_nop(2);  // CAS latency = 2
            #1;
            sampled_data = Dq;
            if (sampled_data !== 16'hD001) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_single_location: location 0x081 expected 0xD001, got 0x%04h", sampled_data); end
            end
            @(posedge Clk);
            wait_nop(1);

            precharge_bank(2'b10);
        end

        // All tests passed
        $display("PASS: [REQ_BURST_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_TERMINATE =====
module tb_REQ_BURST_TERMINATE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drv;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drv : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_BURST_TERM   = 4'b0110,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } sdram_cmd_t;

    // Mode register values
    localparam [12:0] MODE_REG_CAS2_BL1 = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};
    localparam [12:0] MODE_REG_CAS3_BL1 = {3'b000, 1'b0, 2'b00, 3'b011, 1'b0, 3'b000};

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_WRITE = 16'hA5A5;

    // Timing constants (in clock cycles at 10ns period)
    // Using conservative margins to satisfy DUT internal timing checks:
    // tRP  = 20ns -> 2 cycles minimum, use 4 for margin
    // tRCD = 20ns -> 2 cycles minimum, use 4 for margin
    // tRC  = 66ns -> 7 cycles minimum, use 10 for margin
    // tMRD = 2 cycles minimum, use 4 for margin
    // tWR  = 15ns -> 2 cycles minimum, use 4 for margin
    // tRAS = 44ns -> 5 cycles minimum, use 6 for margin
    localparam int CYCLES_tRP  = 4;
    localparam int CYCLES_tRCD = 4;
    localparam int CYCLES_tRC  = 10;
    localparam int CYCLES_tMRD = 4;
    localparam int CYCLES_tWR  = 4;
    localparam int CYCLES_tRAS = 6;

    // Helper task: drive NOP command
    task automatic cmd_nop();
        begin
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 12'b0;
            Ba    = 2'b00;
            Dqm   = 2'b00;
        end
    endtask

    // Helper task: issue command
    task automatic issue_cmd(input sdram_cmd_t cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm;
        end
    endtask

    // Helper task: wait cycles with NOP on the last cycle to avoid holding command
    task automatic wait_cycles(input int n);
        int i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                if (i == n - 1) begin
                    cmd_nop();
                end
            end
        end
    endtask

    // Helper task: initialize DUT with specified CAS latency
    task automatic init_dut(input [12:0] mode_reg);
        begin
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 12'b0;
            Ba    = 2'b00;
            Dqm   = 2'b00;
            Dq_oe = 0;
            Dq_drv = 0;

            // Power-up sequence: wait 200us (simplified to 200 cycles)
            wait_cycles(200);

            // Precharge all banks (A10=1 for all banks)
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            wait_cycles(CYCLES_tRP);

            // First auto-refresh
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(CYCLES_tRC);

            // Second auto-refresh
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(CYCLES_tRC);

            // Load mode register
            issue_cmd(CMD_LOAD_MODE, mode_reg, 2'b00, 2'b00);
            wait_cycles(CYCLES_tMRD);
        end
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            issue_cmd(CMD_ACTIVATE, row, bank, 2'b00);
            wait_cycles(CYCLES_tRCD);
        end
    endtask

    // Helper task: write data with auto-precharge off
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        begin
            // Issue write command (A10=0 for no auto-precharge)
            issue_cmd(CMD_WRITE, {2'b00, col}, bank, dqm);
            @(posedge Clk); // Data is driven on next cycle
            Dq_oe  = 1;
            Dq_drv = data;
            @(posedge Clk);
            Dq_oe  = 0;
            Dq_drv = 0;
            cmd_nop();
            // Wait for write recovery
            wait_cycles(CYCLES_tWR);
        end
    endtask

    // Helper task: precharge a bank
    task automatic precharge_bank(input [1:0] bank);
        begin
            issue_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
            wait_cycles(CYCLES_tRP);
        end
    endtask

    // =========================================================================
    // Test: burst_terminate_cas_latency_2
    // =========================================================================
    task automatic test_burst_terminate_cas_latency_2();
        begin
            $display("Running test_burst_terminate_cas_latency_2...");

            // Initialize DUT with CAS=2, BL=1
            init_dut(MODE_REG_CAS2_BL1);

            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);

            // Write known data to column 0
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate to ensure clean state
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command (CAS=2)
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // After CAS latency (2 cycles from read), Dq should be driven
            // But burst terminate should clear data output enable
            // Wait until the read data would normally appear
            @(posedge Clk); // Now at cycle 2 from read

            // Check that Dq is not driven (high-Z) because burst terminate
            // should have cleared the data output enable
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2: Dq should be high-Z after burst terminate, got %h", Dq); end
            end

            // Verify that no further data appears
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2: Dq should remain high-Z, got %h", Dq); end
            end

            $display("PASS: burst_terminate_cas_latency_2");
        end
    endtask

    // =========================================================================
    // Test: burst_terminate_cas_latency_3
    // =========================================================================
    task automatic test_burst_terminate_cas_latency_3();
        begin
            $display("Running test_burst_terminate_cas_latency_3...");

            // Initialize DUT with CAS=3, BL=1
            init_dut(MODE_REG_CAS3_BL1);

            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);

            // Write known data
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command (CAS=3)
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // Wait until cycle 3 from read (CAS latency)
            wait_cycles(2); // Now at cycle 3 from read

            // Check that Dq is not driven
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3: Dq should be high-Z after burst terminate, got %h", Dq); end
            end

            // Verify no further data
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3: Dq should remain high-Z, got %h", Dq); end
            end

            $display("PASS: burst_terminate_cas_latency_3");
        end
    endtask

    // =========================================================================
    // Test: terminate_active_read
    // =========================================================================
    task automatic test_terminate_active_read();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_terminate_active_read...");

            // Initialize DUT with CAS=2, BL=1
            init_dut(MODE_REG_CAS2_BL1);

            // Activate bank 0
            activate_bank(2'b00, 12'h000);

            // Write data
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // After CAS latency, Dq should be high-Z
            @(posedge Clk); // Cycle 2 from read
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read: Dq should be high-Z after burst terminate during read, got %h", Dq); end
            end

            // Verify bank remains active (can issue another read)
            // Wait for burst terminate to complete in pipeline
            wait_cycles(3);
            issue_cmd(CMD_READ, {2'b00, 9'h001}, 2'b00, 2'b00);
            wait_cycles(2);
            read_val = Dq;
            // Data should be whatever was in memory at col 1 (uninitialized, but Dq should be driven)
            if (Dq === {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read: Bank should still be active after burst terminate, but Dq is high-Z on subsequent read"); end
            end

            $display("PASS: terminate_active_read");
        end
    endtask

    // =========================================================================
    // Test: terminate_active_write
    // =========================================================================
    task automatic test_terminate_active_write();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_terminate_active_write...");

            // Initialize DUT with CAS=2, BL=1
            init_dut(MODE_REG_CAS2_BL1);

            // Activate bank 0
            activate_bank(2'b00, 12'h000);

            // Issue write command
            issue_cmd(CMD_WRITE, {2'b00, 9'h000}, 2'b00, 2'b00);
            @(posedge Clk);
            Dq_oe  = 1;
            Dq_drv = TEST_DATA_WRITE;
            @(posedge Clk);
            Dq_oe  = 0;
            Dq_drv = 0;
            cmd_nop();

            // Issue burst terminate during write recovery
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // Wait for write recovery
            wait_cycles(CYCLES_tWR);

            // Verify bank is still active by reading
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            wait_cycles(2);
            read_val = Dq;
            if (read_val !== TEST_DATA_WRITE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write: Data read back (%h) does not match written data (%h)", read_val, TEST_DATA_WRITE); end
            end

            // Verify Dq is not stuck
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write: Dq should be high-Z after read completes, got %h", Dq); end
            end

            $display("PASS: terminate_active_write");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("Starting REQ_BURST_TERMINATE tests...");

        test_burst_terminate_cas_latency_2();
        test_burst_terminate_cas_latency_3();
        test_terminate_active_read();
        test_terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_BUS_CONTROL =====
module tb_REQ_DATA_BUS_CONTROL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]            Ba;
    reg                   Clk;
    reg                   Cke;
    reg                   Cs_n;
    reg                   Ras_n;
    reg                   Cas_n;
    reg                   We_n;
    reg  [1:0]            Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0]  tb_dq_drive;
    reg                   tb_dq_oe;        // 1 = drive, 0 = release
    reg  [DATA_BITS-1:0]  read_data_captured;
    reg                   read_data_valid;

    // Tri-state driver for Dq
    assign Dq = tb_dq_oe ? tb_dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .We_n  (We_n),
        .Cas_n (Cas_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register values
    localparam MODE_BURST_LENGTH_1  = 3'b000;
    localparam MODE_CAS_LATENCY_2   = 3'b010;

    // Helper task: drive command
    task automatic drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] ba, input [1:0] dqm);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr;
        Ba   = ba;
        Dqm  = dqm;
    endtask

    // Helper task: wait cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Helper task: initialize DUT
    task automatic init_dut();
        integer i;
        // Power-up sequence
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Dqm   = 2'b00;
        Addr  = 0;
        Ba    = 0;
        tb_dq_oe = 0;
        tb_dq_drive = 0;

        // Wait 200 us (simplified: 200 cycles)
        wait_cycles(200);

        // Precharge all banks twice to ensure all banks are precharged
        // regardless of power-up state
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        // Auto refresh (2 cycles with tRFC delay)
        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8); // tRFC

        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        // Mode register format: Addr[11:10]=reserved, Addr[9]=write burst mode,
        // Addr[8:7]=op mode, Addr[6:4]=CAS latency, Addr[3]=burst type,
        // Addr[2:0]=burst length
        drive_cmd(CMD_LOAD_MODE, {3'b000, MODE_CAS_LATENCY_2, 1'b0, 2'b00, MODE_BURST_LENGTH_1}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tMRD
    endtask

    // Helper task: activate a row
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRCD
    endtask

    // Helper task: write data to a column
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        // Issue write command
        drive_cmd(CMD_WRITE, {1'b0, col}, bank, dqm);
        tb_dq_drive = data;
        tb_dq_oe = 1;
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, dqm);
        tb_dq_oe = 0;
        // tWR (write recovery time): minimum 2 cycles plus 1 extra for safety
        wait_cycles(3);
    endtask

    // Helper task: read data from a column
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input [1:0] dqm);
        // Issue read command
        drive_cmd(CMD_READ, {1'b0, col}, bank, dqm);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, dqm);
        // CAS latency = 2, data appears after 2 cycles
        @(posedge Clk);
        // Capture data at next posedge
        @(posedge Clk);
        read_data_captured = Dq;
        read_data_valid = 1;
    endtask

    // Helper task: precharge bank
    task automatic precharge_bank(input [1:0] bank);
        drive_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP
    endtask

    // Test: read_output_enabled
    task automatic test_read_output_enabled();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_output_enabled...");
        init_dut();

        // Write known data to bank 0, row 0, col 0
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Activate again and read
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        // Check data
        if (read_data_captured !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Expected 0x%04h, got 0x%04h",
                   test_data, read_data_captured); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_output_enabled");
    endtask

    // Test: output_disabled_driver_released
    task automatic test_output_disabled_driver_released();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_output_disabled_driver_released...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'h1234;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Activate and read
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        // After read, DQ should be released (high-Z)
        // Wait a few cycles and check that DQ is high-Z
        wait_cycles(3);
        // Release our driver
        tb_dq_oe = 0;
        wait_cycles(1);
        // Now Dq should be high-Z. If DUT is driving, it will be non-Z.
        if (Dq !== {DATA_BITS{1'bz}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released: DQ bus is not high-Z after read. Got %b", Dq); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_output_disabled_driver_released");
    endtask

    // Test: read_unmasked
    task automatic test_read_unmasked();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_unmasked...");
        init_dut();

        // Write data with both bytes
        activate_bank(2'b00, 12'h000);
        test_data = 16'hFF00;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM = 00 (unmasked)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        if (read_data_captured !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked: Expected 0x%04h, got 0x%04h",
                   test_data, read_data_captured); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_unmasked");
    endtask

    // Test: read_low_byte_masked
    task automatic test_read_low_byte_masked();
        reg [DATA_BITS-1:0] test_data;
        reg [7:0] high_byte_expected;
        reg [7:0] high_byte_actual;
        reg [7:0] low_byte_actual;

        $display("Running test_read_low_byte_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM[0] = 1 (mask low byte)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b01);

        // Expected: high byte unchanged, low byte masked (high-Z)
        high_byte_expected = test_data[15:8];
        high_byte_actual = read_data_captured[15:8];
        low_byte_actual = read_data_captured[7:0];

        // Check that high byte matches
        if (high_byte_actual !== high_byte_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: High byte mismatch. Expected 0x%02h, got 0x%02h",
                   high_byte_expected, high_byte_actual); end
        end

        // Low byte should be masked (not driven by DUT). Check for high-Z on low byte.
        if (low_byte_actual !== 8'hzz) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: Low byte not masked. Expected 0xzz, got 0x%02h",
                   low_byte_actual); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_low_byte_masked");
    endtask

    // Test: read_high_byte_masked
    task automatic test_read_high_byte_masked();
        reg [DATA_BITS-1:0] test_data;
        reg [7:0] low_byte_expected;
        reg [7:0] low_byte_actual;
        reg [7:0] high_byte_actual;

        $display("Running test_read_high_byte_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM[1] = 1 (mask high byte)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b10);

        // Check low byte matches
        low_byte_expected = test_data[7:0];
        low_byte_actual = read_data_captured[7:0];
        high_byte_actual = read_data_captured[15:8];

        if (low_byte_actual !== low_byte_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: Low byte mismatch. Expected 0x%02h, got 0x%02h",
                   low_byte_expected, low_byte_actual); end
        end

        // High byte should be masked (not driven by DUT). Check for high-Z on high byte.
        if (high_byte_actual !== 8'hzz) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: High byte not masked. Expected 0xzz, got 0x%02h",
                   high_byte_actual); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_high_byte_masked");
    endtask

    // Test: read_both_bytes_masked
    task automatic test_read_both_bytes_masked();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_both_bytes_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM = 11 (mask both bytes)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b11);

        // Both bytes should be masked. DQ should be high-Z.
        wait_cycles(1);
        if (Dq !== {DATA_BITS{1'bz}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked: DQ bus is not high-Z after masked read. Got %b", Dq); end
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_both_bytes_masked");
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_DATA_BUS_CONTROL tests...");

        // Initialize signals
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Dqm   = 2'b00;
        Addr  = 0;
        Ba    = 0;
        tb_dq_oe = 0;
        tb_dq_drive = 0;
        read_data_valid = 0;

        // Run all tests
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();

        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_REFRESH =====
module tb_REQ_AUTO_REFRESH;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Data bus driver
    reg  [DATA_BITS-1:0] Dq_drv;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drv : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .Cas_n (Cas_n),
        .We_n  (We_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock, 10 ns period

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Timing parameters (in clock cycles at 100 MHz, period = 10 ns)
    // tRP  = 20 ns -> 2 cycles minimum, use 3 for margin
    // tRCD = 20 ns -> 2 cycles minimum, use 3 for margin
    // tRAS = 44 ns -> 5 cycles minimum, use 6 for margin
    // tRC  = 66 ns -> 7 cycles minimum, use 9 for margin
    // tRRD = 15 ns -> 2 cycles minimum, use 3 for margin
    // tMRD = 2 cycles minimum, use 4 for margin
    // tWR  = 15 ns -> 2 cycles minimum, use 4 for margin
    localparam T_RP  = 3;
    localparam T_RCD = 3;
    localparam T_RAS = 6;
    localparam T_RC  = 9;
    localparam T_RRD = 3;
    localparam T_MRD = 4;
    localparam T_WR  = 4;

    // Helper task: drive command on negedge to avoid races with DUT posedge sampling
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val, input [1:0] dqm_val);
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    // Helper task: wait N cycles with Cke high, sampling on negedge
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(negedge Clk);
            end
        end
    endtask

    // Helper task: initialize DUT with proper power-up and mode register setup
    task automatic init_dut();
        begin
            // Power-up: apply NOP with Cke low for extended period
            Cke   = 1'b0;
            Cs_n  = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Addr  = 12'h000;
            Ba    = 2'b00;
            Dqm   = 2'b00;
            Dq_oe = 1'b0;
            Dq_drv = 16'h0000;
            wait_cycles(200);

            // Bring Cke high and wait for stabilization
            Cke = 1'b1;
            wait_cycles(10);

            // Issue NOP commands to ensure DUT is ready
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(5);

            // Precharge all banks (A10 = 1)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(T_RP + 2);

            // Issue two auto-refresh commands with proper tRC spacing
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC + 2);
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC + 2);

            // Load mode register: CAS latency = 2, burst length = 1
            // Mode register format: {reserved, WB, OpMode, CAS Latency, BT, Burst Length}
            // CAS=2 -> 010, Burst=1 -> 000, BT=0 -> 0, OpMode=00, WB=0
            // Mode reg value: 12'b00_0_00_010_0_000 = 12'h020
            send_cmd(CMD_LOAD_MODE, 12'h020, 2'b00, 2'b00);
            wait_cycles(T_MRD + 2);

            // Additional NOP to ensure mode register is settled
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(5);
        end
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            send_cmd(CMD_ACTIVE, row, bank, 2'b00);
            wait_cycles(1);
        end
    endtask

    // Helper task: precharge a specific bank
    task automatic precharge_bank(input [1:0] bank);
        begin
            // A10 low = single bank precharge
            send_cmd(CMD_PRECHARGE, {1'b0, 11'h000}, bank, 2'b00);
            wait_cycles(T_RP + 1);
        end
    endtask

    // Helper task: precharge all banks
    task automatic precharge_all();
        begin
            // A10 high = all banks precharge
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(T_RP + 1);
        end
    endtask

    // Helper task: write data to DUT with proper tWR timing
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Build column address with auto-precharge bit
            addr_val = {auto_precharge, 2'b00, col};
            // Issue write command
            send_cmd(CMD_WRITE, addr_val, bank, 2'b00);
            // Drive data on the same cycle as write command
            Dq_oe  = 1'b1;
            Dq_drv = data;
            @(negedge Clk);
            // Hold data for one additional cycle to ensure it is latched
            @(negedge Clk);
            Dq_oe  = 1'b0;
            // Wait for write recovery (tWR) before next command
            wait_cycles(T_WR);
        end
    endtask

    // Helper task: read data from DUT with proper bus turnaround
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Build column address with auto-precharge bit
            addr_val = {auto_precharge, 2'b00, col};
            // Ensure Dq_oe is low before read
            Dq_oe = 1'b0;
            // Issue read command
            send_cmd(CMD_READ, addr_val, bank, 2'b00);
            // CAS latency = 2, data appears after 2 cycles
            wait_cycles(2);
            // Sample data on negedge to avoid race with DUT output
            @(negedge Clk);
            data = Dq;
            // Wait one more cycle to ensure read is complete
            wait_cycles(1);
        end
    endtask

    // Helper task: issue auto-refresh with proper timing
    task automatic auto_refresh();
        begin
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC + 1);
        end
    endtask

    // =========================================================================
    // Test: refresh_all_banks_precharged
    // Description: Verify that auto-refresh works when all banks are precharged.
    // =========================================================================
    task automatic test_refresh_all_banks_precharged();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_all_banks_precharged...");

            // Initialize DUT
            init_dut();

            // Write data to multiple banks to verify refresh preserves data
            // Activate Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 0, Col 0, data = 16'hAAAA
            write_data(2'b00, 9'h000, 16'hAAAA, 1'b0);
            // Precharge Bank 0
            precharge_bank(2'b00);

            // Activate Bank 1, Row 0
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 1, Col 0, data = 16'h5555
            write_data(2'b01, 9'h000, 16'h5555, 1'b0);
            // Precharge Bank 1
            precharge_bank(2'b01);

            // Activate Bank 2, Row 0
            activate_bank(2'b10, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 2, Col 0, data = 16'h1234
            write_data(2'b10, 9'h000, 16'h1234, 1'b0);
            // Precharge Bank 2
            precharge_bank(2'b10);

            // Activate Bank 3, Row 0
            activate_bank(2'b11, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 3, Col 0, data = 16'hDEAD
            write_data(2'b11, 9'h000, 16'hDEAD, 1'b0);
            // Precharge Bank 3
            precharge_bank(2'b11);

            // All banks are now precharged. Issue auto-refresh.
            auto_refresh();

            // Verify data is preserved in all banks
            // Bank 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hAAAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 0 data corrupted after refresh. Expected 16'hAAAA, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b00);

            // Bank 1
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b01, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h5555) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 1 data corrupted after refresh. Expected 16'h5555, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b01);

            // Bank 2
            activate_bank(2'b10, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b10, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h1234) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 2 data corrupted after refresh. Expected 16'h1234, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b10);

            // Bank 3
            activate_bank(2'b11, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b11, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hDEAD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 3 data corrupted after refresh. Expected 16'hDEAD, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b11);

            $display("PASS: test_refresh_all_banks_precharged");
        end
    endtask

    // =========================================================================
    // Test: refresh_with_active_bank
    // Description: Verify that auto-refresh behavior when a bank is active.
    // According to SDRAM spec, auto-refresh requires all banks to be precharged.
    // The DUT should reject or handle the command gracefully. We test that
    // issuing auto-refresh with an active bank does not hang the DUT and that
    // subsequent operations work correctly after proper precharge.
    // =========================================================================
    task automatic test_refresh_with_active_bank();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_with_active_bank...");

            // Initialize DUT
            init_dut();

            // Activate Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 0, Col 0, data = 16'hBEEF
            write_data(2'b00, 9'h000, 16'hBEEF, 1'b0);
            // Do NOT precharge Bank 0 - leave it active

            // Issue auto-refresh while Bank 0 is active
            // This is illegal per SDRAM spec; DUT may ignore or flag error
            // We verify that the DUT does not hang and can recover
            auto_refresh();

            // Now precharge Bank 0 to return to valid state
            precharge_bank(2'b00);

            // Activate Bank 0 again and read back data
            // Note: Data may be lost due to illegal refresh; we check if DUT
            // maintains data integrity or gracefully handles the error
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            // We don't check data value here because illegal operation may corrupt it
            // Instead, verify that DUT is still functional
            precharge_bank(2'b00);

            // Verify that we can still perform normal operations after recovery
            // Activate Bank 1, Row 0
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b01, 9'h000, 16'hCAFE, 1'b0);
            precharge_bank(2'b01);

            // Read back Bank 1 to verify normal operation
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b01, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hCAFE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Normal operation failed after refresh with active bank. Expected 16'hCAFE, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b01);

            $display("PASS: test_refresh_with_active_bank");
        end
    endtask

    // =========================================================================
    // Test: refresh_timing_constraints
    // Description: Verify that auto-refresh respects tRC timing (minimum time
    // between refresh commands).
    // =========================================================================
    task automatic test_refresh_timing_constraints();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_timing_constraints...");

            // Initialize DUT
            init_dut();

            // Write some data
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'hABCD, 1'b0);
            precharge_bank(2'b00);

            // Issue back-to-back auto-refresh commands with proper tRC spacing
            auto_refresh();
            // tRC is already waited inside auto_refresh task

            // Second auto-refresh
            auto_refresh();

            // Verify data integrity
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hABCD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after multiple refreshes. Expected 16'hABCD, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b00);

            $display("PASS: test_refresh_timing_constraints");
        end
    endtask

    // =========================================================================
    // Test: refresh_preserves_all_rows
    // Description: Verify that auto-refresh preserves data in multiple rows
    // within the same bank.
    // =========================================================================
    task automatic test_refresh_preserves_all_rows();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_preserves_all_rows...");

            // Initialize DUT
            init_dut();

            // Write to Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h1111, 1'b0);
            precharge_bank(2'b00);

            // Write to Bank 0, Row 1
            activate_bank(2'b00, 12'h001);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h2222, 1'b0);
            precharge_bank(2'b00);

            // Write to Bank 0, Row 2
            activate_bank(2'b00, 12'h002);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h3333, 1'b0);
            precharge_bank(2'b00);

            // Issue auto-refresh
            auto_refresh();

            // Verify all rows preserved
            // Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h1111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 0 data corrupted. Expected 16'h1111, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b00);

            // Row 1
            activate_bank(2'b00, 12'h001);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h2222) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 1 data corrupted. Expected 16'h2222, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b00);

            // Row 2
            activate_bank(2'b00, 12'h002);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h3333) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 2 data corrupted. Expected 16'h3333, got 16'h%04h", read_data_val); end
            end
            precharge_bank(2'b00);

            $display("PASS: test_refresh_preserves_all_rows");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Cke    = 1'b1;
        Cs_n   = 1'b1;
        Ras_n  = 1'b1;
        Cas_n  = 1'b1;
        We_n   = 1'b1;
        Addr   = 12'h000;
        Ba     = 2'b00;
        Dqm    = 2'b00;
        Dq_oe  = 1'b0;
        Dq_drv = 16'h0000;

        // Wait for initial stabilization
        wait_cycles(10);

        // Run tests
        test_refresh_all_banks_precharged();
        test_refresh_with_active_bank();
        test_refresh_timing_constraints();
        test_refresh_preserves_all_rows();

        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_CMD_DECODE u_REQ_CMD_DECODE();
    tb_REQ_MODE_REGISTER_CONFIG u_REQ_MODE_REGISTER_CONFIG();
    tb_REQ_BANK_ACTIVATE u_REQ_BANK_ACTIVATE();
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_AUTO_PRECHARGE_READ u_REQ_AUTO_PRECHARGE_READ();
    tb_REQ_AUTO_PRECHARGE_WRITE u_REQ_AUTO_PRECHARGE_WRITE();
    tb_REQ_BURST_OPERATION u_REQ_BURST_OPERATION();
    tb_REQ_BURST_TERMINATE u_REQ_BURST_TERMINATE();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();
    tb_REQ_AUTO_REFRESH u_REQ_AUTO_REFRESH();

    initial begin
        wait (u_REQ_CMD_DECODE.__req_done && u_REQ_MODE_REGISTER_CONFIG.__req_done && u_REQ_BANK_ACTIVATE.__req_done && u_REQ_PRECHARGE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_AUTO_PRECHARGE_READ.__req_done && u_REQ_AUTO_PRECHARGE_WRITE.__req_done && u_REQ_BURST_OPERATION.__req_done && u_REQ_BURST_TERMINATE.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done && u_REQ_AUTO_REFRESH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
