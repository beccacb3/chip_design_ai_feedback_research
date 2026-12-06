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

    // Internal command encoding constants (from specification)
    localparam [3:0] CMD_ACTIVATE           = 4'b0011;
    localparam [3:0] CMD_AUTO_REFRESH       = 4'b0001;
    localparam [3:0] CMD_BURST_TERMINATE    = 4'b0110;
    localparam [3:0] CMD_LOAD_MODE_REGISTER = 4'b0000;
    localparam [3:0] CMD_PRECHARGE          = 4'b0010;
    localparam [3:0] CMD_READ               = 4'b0101;
    localparam [3:0] CMD_WRITE              = 4'b0100;
    localparam [3:0] CMD_NOP                = 4'b0111;
    localparam [3:0] CMD_CHIP_DESELECTED    = 4'b1xxx; // Cs_n = 1

    // Task to apply a command and wait one clock cycle
    task apply_command(
        input [3:0] cmd,
        input [ADDR_BITS-1:0] addr_val,
        input [1:0] ba_val,
        input [1:0] dqm_val
    );
    begin
        // Drive signals away from clock edge
        @(negedge Clk);
        case (cmd)
            CMD_ACTIVATE: begin
                Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1;
            end
            CMD_AUTO_REFRESH: begin
                Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1;
            end
            CMD_BURST_TERMINATE: begin
                Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 0;
            end
            CMD_LOAD_MODE_REGISTER: begin
                Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0;
            end
            CMD_PRECHARGE: begin
                Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0;
            end
            CMD_READ: begin
                Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1;
            end
            CMD_WRITE: begin
                Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0;
            end
            CMD_NOP: begin
                Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1;
            end
            default: begin // CHIP_DESELECTED
                Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            end
        endcase
        Addr = addr_val;
        Ba   = ba_val;
        Dqm  = dqm_val;
        Cke  = 1'b1;
        @(negedge Clk);
    end
    endtask

    // Task to check internal command signals
    task check_command(
        input [3:0] expected_cmd,
        input string cmd_name
    );
    begin
        // Wait for DUT to process command (next posedge)
        @(posedge Clk);
        #1; // Small delay for combinational logic to settle

        // Check internal command registers
        // Command[0] should reflect the most recent command
        case (expected_cmd)
            CMD_ACTIVATE: begin
                if (dut.Command[0] !== 4'b0011)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded correctly. Expected 4'b0011, got %b", dut.Command[0]);
            end
            CMD_AUTO_REFRESH: begin
                if (dut.Command[0] !== 4'b0001)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto-refresh command not decoded correctly. Expected 4'b0001, got %b", dut.Command[0]);
            end
            CMD_BURST_TERMINATE: begin
                if (dut.Command[0] !== 4'b0110)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Burst terminate command not decoded correctly. Expected 4'b0110, got %b", dut.Command[0]);
            end
            CMD_LOAD_MODE_REGISTER: begin
                if (dut.Command[0] !== 4'b0000)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Load mode register command not decoded correctly. Expected 4'b0000, got %b", dut.Command[0]);
            end
            CMD_PRECHARGE: begin
                if (dut.Command[0] !== 4'b0010)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded correctly. Expected 4'b0010, got %b", dut.Command[0]);
            end
            CMD_READ: begin
                if (dut.Command[0] !== 4'b0101)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Read command not decoded correctly. Expected 4'b0101, got %b", dut.Command[0]);
            end
            CMD_WRITE: begin
                if (dut.Command[0] !== 4'b0100)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Write command not decoded correctly. Expected 4'b0100, got %b", dut.Command[0]);
            end
            CMD_NOP: begin
                if (dut.Command[0] !== 4'b0111)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP command not decoded correctly. Expected 4'b0111, got %b", dut.Command[0]);
            end
            default: begin // CHIP_DESELECTED
                // When chip is deselected, command should be NOP (4'b0111)
                if (dut.Command[0] !== 4'b0111)
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Chip deselected should decode as NOP. Expected 4'b0111, got %b", dut.Command[0]);
            end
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

        // Wait for reset/initialization
        repeat(5) @(posedge Clk);

        // Test 1: Activate command
        $display("Testing Activate command...");
        apply_command(CMD_ACTIVATE, 12'h555, 2'b01, 2'b00);
        check_command(CMD_ACTIVATE, "Activate");

        // Test 2: Auto-refresh command
        $display("Testing Auto-refresh command...");
        apply_command(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
        check_command(CMD_AUTO_REFRESH, "Auto-refresh");

        // Test 3: Burst terminate command
        $display("Testing Burst terminate command...");
        apply_command(CMD_BURST_TERMINATE, 12'h000, 2'b00, 2'b00);
        check_command(CMD_BURST_TERMINATE, "Burst terminate");

        // Test 4: Load mode register command
        $display("Testing Load mode register command...");
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h033, 2'b00, 2'b00);
        check_command(CMD_LOAD_MODE_REGISTER, "Load mode register");

        // Test 5: Precharge command
        $display("Testing Precharge command...");
        apply_command(CMD_PRECHARGE, 12'h400, 2'b10, 2'b00);
        check_command(CMD_PRECHARGE, "Precharge");

        // Test 6: Read command
        $display("Testing Read command...");
        apply_command(CMD_READ, 12'h100, 2'b11, 2'b00);
        check_command(CMD_READ, "Read");

        // Test 7: Write command
        $display("Testing Write command...");
        apply_command(CMD_WRITE, 12'h200, 2'b01, 2'b11);
        check_command(CMD_WRITE, "Write");

        // Test 8: NOP command
        $display("Testing NOP command...");
        apply_command(CMD_NOP, 12'h000, 2'b00, 2'b00);
        check_command(CMD_NOP, "NOP");

        // Test 9: Chip deselected (Cs_n = 1)
        $display("Testing Chip deselected...");
        apply_command(CMD_CHIP_DESELECTED, 12'h000, 2'b00, 2'b00);
        check_command(CMD_CHIP_DESELECTED, "Chip deselected");

        // Test 10: Verify command pipeline shifting
        $display("Testing command pipeline shifting...");
        // Apply a sequence of commands and verify they shift through the pipeline
        apply_command(CMD_ACTIVATE, 12'hAAA, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Command[0] !== 4'b0011)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[0] should be Activate (4'b0011), got %b", dut.Command[0]);

        apply_command(CMD_READ, 12'h100, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Command[0] !== 4'b0101)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[0] should be Read (4'b0101), got %b", dut.Command[0]);
        if (dut.Command[1] !== 4'b0011)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[1] should be Activate (4'b0011), got %b", dut.Command[1]);

        apply_command(CMD_WRITE, 12'h200, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Command[0] !== 4'b0100)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[0] should be Write (4'b0100), got %b", dut.Command[0]);
        if (dut.Command[1] !== 4'b0101)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[1] should be Read (4'b0101), got %b", dut.Command[1]);
        if (dut.Command[2] !== 4'b0011)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Pipeline test: Command[2] should be Activate (4'b0011), got %b", dut.Command[2]);

        // Test 11: Verify Cke gating
        $display("Testing Cke gating...");
        @(negedge Clk);
        Cke = 0;
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        @(negedge Clk);
        Cke = 1;
        @(posedge Clk);
        #1;
        // When Cke is low, command should not be latched (previous command should remain)
        // The command should be NOP or previous command
        if (dut.Command[0] !== 4'b0100) // Previous command was Write
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Cke gating failed. Command should not update when Cke is low. Expected 4'b0100, got %b", dut.Command[0]);

        // Test 12: Verify address and bank latching with commands
        $display("Testing address and bank latching...");
        apply_command(CMD_ACTIVATE, 12'hABC, 2'b10, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Bank_addr[0] !== 2'b10)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched correctly for Activate. Expected 2'b10, got %b", dut.Bank_addr[0]);
        // Row address is stored in bank-specific registers, check B2_row_addr for bank 2
        if (dut.B2_row_addr !== 12'hABC)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Row address not latched correctly for Activate. Expected 12'hABC, got %h", dut.B2_row_addr);

        apply_command(CMD_READ, 12'hDEF, 2'b01, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Col_addr[0] !== 9'hDEF)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Column address not latched correctly for Read. Expected 9'hDEF, got %h", dut.Col_addr[0]);
        if (dut.Bank_addr[0] !== 2'b01)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Bank address not latched correctly for Read. Expected 2'b01, got %b", dut.Bank_addr[0]);

        // Test 13: Verify auto precharge flag for read/write with A10 high
        $display("Testing auto precharge flag...");
        apply_command(CMD_READ, {1'b1, 11'h000}, 2'b00, 2'b00); // A10 = 1
        @(posedge Clk);
        #1;
        if (dut.Auto_precharge[0] !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Read with A10 high. Expected 1, got %b", dut.Auto_precharge[0]);

        apply_command(CMD_WRITE, {1'b1, 11'h000}, 2'b00, 2'b00); // A10 = 1
        @(posedge Clk);
        #1;
        if (dut.Auto_precharge[0] !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto precharge flag not set for Write with A10 high. Expected 1, got %b", dut.Auto_precharge[0]);

        // Test 14: Verify precharge all banks vs single bank (A10)
        $display("Testing precharge all banks vs single bank...");
        apply_command(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00); // A10 = 1, precharge all
        @(posedge Clk);
        #1;
        // Check that all banks are precharged (Pc_b* should be 1)
        if (dut.Pc_b0 !== 1'b1 || dut.Pc_b1 !== 1'b1 || dut.Pc_b2 !== 1'b1 || dut.Pc_b3 !== 1'b1)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge all banks failed. Expected all Pc_b* = 1");

        // Test 15: Verify load mode register address latching
        $display("Testing load mode register address latching...");
        apply_command(CMD_LOAD_MODE_REGISTER, 12'h037, 2'b00, 2'b00);
        @(posedge Clk);
        #1;
        if (dut.Mode_reg !== 12'h037)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Mode register not loaded correctly. Expected 12'h037, got %h", dut.Mode_reg);

        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

endmodule
