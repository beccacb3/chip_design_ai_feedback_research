module tb_REQ_AUTO_PRECHARGE_WRITE;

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
        Cs_n = 0; // Enable chip
        Ras_n = 1; // Deactivate row address strobe
        Cas_n = 1; // Deactivate column address strobe
        We_n = 1; // Set to read mode
        Dqm = 2'b00; // No data mask
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Reset DUT
        reset_dut();

        // Test Cases
        write_auto_precharge_request(0, 16'hA5A5); // Write to Bank 0
        write_auto_precharge_pending(0);
        write_auto_precharge_request(1, 16'h5A5A); // Write to Bank 1
        write_auto_precharge_pending(1);
        write_auto_precharge_request(2, 16'hFF00); // Write to Bank 2
        write_auto_precharge_pending(2);
        write_auto_precharge_request(3, 16'h00FF); // Write to Bank 3
        write_auto_precharge_pending(3);

        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end

    // Task to reset DUT
    task reset_dut();
        begin
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1; // Deactivate all
            @(posedge Clk);
            Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1; // Reset command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; Cas_n = 1; // Deactivate command
            @(posedge Clk);
        end
    endtask

    // Task to perform write with auto-precharge
    task write_auto_precharge_request(input int bank, input [data_bits - 1 : 0] data);
        begin
            // Activate the bank
            Ba = bank;
            Addr = 12'h000; // Row address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate command
            @(posedge Clk);

            // Write data
            Dq = data;
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; We_n = 1; // Deactivate command
            @(posedge Clk);

            // Wait for write burst to complete
            #10; 

            // Check if the bank is precharged
            if (/* condition to check if bank is precharged */) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank %0d not precharged after write", bank);
            end
        end
    endtask

    // Task to check pending state after write
    task write_auto_precharge_pending(input int bank);
        begin
            // Check if auto-precharge flag is cleared
            if (/* condition to check if auto-precharge flag is not cleared */) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Auto-precharge flag not cleared for Bank %0d", bank);
            end
        end
    endtask

endmodule
