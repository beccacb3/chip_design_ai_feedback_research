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
    mt48lc8m16a2 #() dut (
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
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 0;

        // Reset DUT
        reset_dut();

        // Test Cases
        write_auto_precharge_request(0, 16'hA5A5); // Write to Bank 0
        write_auto_precharge_pending(0);
        
        write_auto_precharge_request(1, 16'hB5B5); // Write to Bank 1
        write_auto_precharge_pending(1);
        
        write_auto_precharge_request(2, 16'hC5C5); // Write to Bank 2
        write_auto_precharge_pending(2);
        
        write_auto_precharge_request(3, 16'hD5D5); // Write to Bank 3
        write_auto_precharge_pending(3);

        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end

    // Task to reset DUT
    task reset_dut();
        begin
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle
            Cs_n = 0; // Enable chip
            Ras_n = 1; // Deactivate
            Cas_n = 1; // Deactivate
            We_n = 1; // Disable write
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to perform write with auto-precharge
    task write_auto_precharge_request(input int bank, input logic [data_bits - 1 : 0] data);
        begin
            // Set address for write operation
            Addr = {bank, 9'b0}; // Assuming lower bits are column address
            Ba = bank;
            Dq = data;

            // Issue write command
            Cs_n = 0; // Chip select
            Ras_n = 0; // Activate
            Cas_n = 0; // Column address strobe
            We_n = 0; // Write enable
            #10; // Wait for a clock cycle

            // End write command
            We_n = 1; // Disable write
            Ras_n = 1; // Deactivate
            Cas_n = 1; // Disable column address strobe
            #10; // Wait for a clock cycle

            // Check if auto-precharge is set
            if (dut.Auto_precharge[bank] !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Auto-precharge not requested for bank %0d", bank);
            end
        end
    endtask

    // Task to check pending state after write
    task write_auto_precharge_pending(input int bank);
        begin
            // Wait for the write burst to complete based on tRAS
            #44; // Assuming tRAS is 44 time units

            // Check if the bank is precharged
            if (bank == 0 && dut.Pc_b0 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 not precharged after pending check");
            end else if (bank == 1 && dut.Pc_b1 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 1 not precharged after pending check");
            end else if (bank == 2 && dut.Pc_b2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 2 not precharged after pending check");
            end else if (bank == 3 && dut.Pc_b3 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 3 not precharged after pending check");
            end

            // Check if auto-precharge flag is cleared
            if (dut.Auto_precharge !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Auto-precharge flag not cleared for bank %0d", bank);
            end
        end
    endtask

endmodule
