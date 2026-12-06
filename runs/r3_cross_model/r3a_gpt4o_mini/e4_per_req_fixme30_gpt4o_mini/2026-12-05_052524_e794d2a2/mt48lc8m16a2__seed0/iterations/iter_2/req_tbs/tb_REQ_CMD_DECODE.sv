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

    // DUT Instance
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test Procedure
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

        // Initialize the DUT state with an activate command
        issue_command(0, 0, 1, 1, 12'h000, 2'b00); // Activate command
        check_command("activate_command", 1, 0, 0, 0);

        // Test auto-refresh command
        issue_command(0, 0, 0, 1, 12'h000, 2'b00); // Auto-refresh command
        check_command("auto_refresh_command", 1, 0, 0, 0);

        // Test burst terminate command
        issue_command(0, 1, 0, 1, 12'h000, 2'b00); // Burst terminate command
        check_command("burst_terminate_command", 0, 1, 0, 0);

        // Test load mode register command
        issue_command(0, 0, 1, 0, 12'h000, 2'b00); // Load mode register command
        check_command("load_mode_register_command", 0, 0, 1, 0);

        // Test precharge command
        issue_command(0, 1, 1, 1, 12'h000, 2'b00); // Precharge command
        check_command("precharge_command", 0, 1, 1, 0);

        // Test read command
        issue_command(0, 1, 0, 1, 12'h000, 2'b00); // Read command
        check_command("read_command", 0, 1, 0, 0);

        // Test write command
        issue_command(0, 1, 0, 0, 12'h000, 2'b00); // Write command
        Dq = 16'hABCD; // Sample data
        @(posedge Clk);
        check_command("write_command", 0, 1, 0, 0);

        // Test nop command
        issue_command(0, 1, 1, 1, 12'h000, 2'b00); // NOP command
        check_command("nop_command", 0, 1, 1, 0);

        // Test chip deselected
        Cs_n = 1; // Chip deselected
        @(posedge Clk);
        check_command("chip_deselected", 1, 1, 1, 1);

        // If all checks pass
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end

    // Command Issue Task
    task issue_command(input logic cs_n, input logic ras_n, input logic cas_n, input logic we_n, input [addr_bits - 1 : 0] addr, input [1 : 0] ba);
        begin
            Cs_n = cs_n;
            Ras_n = ras_n;
            Cas_n = cas_n;
            We_n = we_n;
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
        end
    endtask

    // Command Check Task
    task check_command(input string command_name, input logic expected_cs_n, input logic expected_ras_n, input logic expected_cas_n, input logic expected_we_n);
        begin
            if (Cs_n !== expected_cs_n || Ras_n !== expected_ras_n || Cas_n !== expected_cas_n || We_n !== expected_we_n) begin
                $fatal(1, "FAIL: [REQ_CMD_DECODE] %s command failed to decode correctly", command_name);
            end
        end
    endtask

endmodule
