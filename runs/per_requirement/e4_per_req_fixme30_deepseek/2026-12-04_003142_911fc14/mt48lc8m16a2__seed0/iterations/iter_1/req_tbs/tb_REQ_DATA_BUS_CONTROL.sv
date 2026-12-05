`timescale 1ns/1ps

module tb_REQ_DATA_BUS_CONTROL;
    // DUT interface signals
    wire [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] dq_drive;
    logic [15:0] expected_data;
    logic [15:0] write_data;
    integer      test_count;
    
    // Drive Dq through continuous assignment
    assign Dq = dq_drive;
    
    // DUT instantiation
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task issue_command;
        input [3:0] cmd;
        input [11:0] addr;
        input [1:0] bank;
        input [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = bank;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Command definitions
    localparam NOP     = 4'b0111;
    localparam ACTIVE  = 4'b0011;
    localparam READ    = 4'b0101;
    localparam WRITE   = 4'b0100;
    localparam PRECHARGE = 4'b0010;
    localparam LOAD_MODE = 4'b0000;
    localparam REFRESH = 4'b0001;
    
    // Mode register settings: CAS latency = 2, burst length = 1
    localparam MODE_REG = 12'b000000010010;
    
    // Initialize
    initial begin
        test_count = 0;
        dq_drive = 16'hZ;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        
        // Wait for reset
        repeat (5) @(negedge Clk);
        
        // Initialize SDRAM
        init_sdram();
        
        // Test scenarios
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end
    
    // Initialize SDRAM
    task init_sdram;
        begin
            // Load mode register
            issue_command(LOAD_MODE, MODE_REG, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (3) @(negedge Clk);
            
            // Activate bank 0, row 0
            issue_command(ACTIVE, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
        end
    endtask
    
    // Test: Read output enabled
    task test_read_output_enabled;
        begin
            // Write data first
            write_data = 16'hA5A5;
            issue_command(WRITE, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = write_data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read data
            issue_command(READ, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Check output
            if (Dq !== write_data) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled - Expected %h, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Output disabled driver released
    task test_output_disabled_driver_released;
        begin
            // Issue NOP to disable output
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            repeat (2) @(negedge Clk);
            
            // Check high-impedance
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released - Expected high-Z, got %h", Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read unmasked
    task test_read_unmasked;
        begin
            // Write data
            write_data = 16'h3C3C;
            issue_command(WRITE, 12'h001, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = write_data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with no mask
            issue_command(READ, 12'h001, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            if (Dq !== write_data) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked - Expected %h, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read low byte masked
    task test_read_low_byte_masked;
        begin
            // Write data
            write_data = 16'hF0F0;
            issue_command(WRITE, 12'h002, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = write_data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with low byte masked
            issue_command(READ, 12'h002, 2'b00, 2'b01);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: high byte valid, low byte high-Z
            if (Dq[15:8] !== write_data[15:8] || Dq[7:0] !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked - Expected %h with low byte Z, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read high byte masked
    task test_read_high_byte_masked;
        begin
            // Write data
            write_data = 16'h0FF0;
            issue_command(WRITE, 12'h003, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = write_data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with high byte masked
            issue_command(READ, 12'h003, 2'b00, 2'b10);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: low byte valid, high byte high-Z
            if (Dq[7:0] !== write_data[7:0] || Dq[15:8] !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked - Expected %h with high byte Z, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read both bytes masked
    task test_read_both_bytes_masked;
        begin
            // Write data
            write_data = 16'h55AA;
            issue_command(WRITE, 12'h004, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = write_data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with both bytes masked
            issue_command(READ, 12'h004, 2'b00, 2'b11);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: both bytes high-Z
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked - Expected high-Z, got %h", Dq);
            end
            test_count++;
        end
    endtask
    
endmodule
