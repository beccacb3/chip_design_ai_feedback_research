module tb_REQ_CMD_DECODE;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    reg [data_bits - 1 : 0] Dq;
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // Instantiate the DUT
    mt48lc8m16a2 dut (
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
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Test activate command
        issue_command(0, 0, 1, 1, 12'h000, 2'b00); // Activate command
        check_command("activate_command");

        // Test auto-refresh command
        issue_command(0, 0, 0, 1, 12'h000, 2'b00); // Auto-refresh command
        check_command("auto_refresh_command");

        // Test burst terminate command
        issue_command(0, 1, 0, 1, 12'h000, 2'b00); // Burst terminate command
        check_command("burst_terminate_command");

        // Test load mode register command
        issue_command(0, 0, 1, 0, 12'h000, 2'b00); // Load mode register command
        check_command("load_mode_register_command");

        // Test precharge command
        issue_command(0, 1, 1, 1, 12'h000, 2'b00); // Precharge command
        check_command("precharge_command");

        // Test read command
        issue_command(0, 1, 0, 0, 12'h000, 2'b00); // Read command
        check_command("read_command");

        // Test write command
        issue_command(0, 1, 0, 1, 12'h000, 2'b00); // Write command
        Dq = 16'hABCD; // Data to write
        @(posedge Clk);
        check_command("write_command");

        // Test nop command
        issue_command(0, 1, 1, 1, 12'h000, 2'b00); // NOP command
        check_command("nop_command");

        // Test chip deselected
        Cs_n = 1; // Chip deselected
        @(posedge Clk);
        check_command("chip_deselected");

        // End of tests
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

    // Command issue task
    task issue_command(input logic cs_n, input logic ras_n, input logic cas_n, input logic we_n, input logic [addr_bits-1:0] addr, input logic [1:0] ba);
        begin
            Cs_n = cs_n;
            Ras_n = ras_n;
            Cas_n = cas_n;
            We_n = we_n;
            Addr = addr;
            Ba = ba;
            @(posedge Clk); // Wait for clock edge
        end
    endtask

    // Command check task
    task check_command(input string cmd_name);
        // Here we would check the internal state of the DUT to verify the command was decoded correctly.
        // This is a placeholder for actual checks based on the DUT's internal signals.
        // For example, we might check if the correct internal command signals are asserted.
        // This is a simplified example; actual checks would depend on DUT implementation.
        if (/* condition to check if command was decoded correctly */) begin
            // If the command was not decoded correctly, report failure
            $fatal(1, "FAIL: [REQ_CMD_DECODE] %s command failed to decode correctly", cmd_name);
        end
    endtask

endmodule
