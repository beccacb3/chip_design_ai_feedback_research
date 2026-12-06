module tb_REQ_CMD_DECODE;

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
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[0] expected %b, got %b", desc, expected, dut.Command[0]);
            1: if (dut.Command[1] !== expected)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[1] expected %b, got %b", desc, expected, dut.Command[1]);
            2: if (dut.Command[2] !== expected)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[2] expected %b, got %b", desc, expected, dut.Command[2]);
            3: if (dut.Command[3] !== expected)
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s: Command[3] expected %b, got %b", desc, expected, dut.Command[3]);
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
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched for Activate. Expected 2'b10, got %b", dut.Bank_addr[0]);
        if (dut.B2_row_addr !== 12'hABC)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Row address not latched for Activate. Expected 12'hABC, got %h", dut.B2_row_addr);

        // Read from bank 1 (need to activate first)
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b01, 12'hDEF);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_READ, {1'b0, 1'b0, 10'h07F}, 2'b01, 2'b00);
        if (dut.Col_addr[0] !== 9'h07F)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Column address not latched for Read. Expected 9'h07F, got %h", dut.Col_addr[0]);
        if (dut.Bank_addr[0] !== 2'b01)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched for Read. Expected 2'b01, got %b", dut.Bank_addr[0]);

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
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Read with A10 high. Expected 1, got %b", dut.Auto_precharge[0]);

        // Activate again and test Write with A10 = 1
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        activate_bank(2'b00, 12'h200);
        wait_cycles(ns_to_cycles(T_RCD));
        apply_command(CMD_WRITE, {1'b1, 1'b0, 10'h000}, 2'b00, 2'b00);
        if (dut.Auto_precharge[0] !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Write with A10 high. Expected 1, got %b", dut.Auto_precharge[0]);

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
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge all banks failed. Expected all Pc_b* = 1, got Pc_b0=%b Pc_b1=%b Pc_b2=%b Pc_b3=%b",
                     dut.Pc_b0, dut.Pc_b1, dut.Pc_b2, dut.Pc_b3);

        // Now test single bank precharge
        activate_bank(2'b00, 12'h005);
        wait_cycles(ns_to_cycles(T_RRD));
        activate_bank(2'b01, 12'h006);
        wait_cycles(ns_to_cycles(T_RCD));

        // Precharge only bank 0 (A10 = 0, Ba specifies bank)
        apply_command(CMD_PRECHARGE, {1'b0, 1'b0, 10'h000}, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_RP));
        if (dut.Pc_b0 !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Single bank precharge: Bank 0 should be precharged. Pc_b0=%b", dut.Pc_b0);
        if (dut.Pc_b1 !== 1'b0)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Single bank precharge: Bank 1 should remain active. Pc_b1=%b", dut.Pc_b1);

        // ============================================
        // Test 15: Load mode register address latching
        // ============================================
        $display("Testing load mode register address latching...");
        precharge_all_banks();
        wait_cycles(ns_to_cycles(T_RP));
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h037, 2'b00, 2'b00);
        wait_cycles(ns_to_cycles(T_MRD));
        if (dut.Mode_reg !== 12'h037)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Mode register not loaded correctly. Expected 12'h037, got %h", dut.Mode_reg);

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
        $finish;
    end

endmodule
