`timescale 1ns/1ps

module tb_REQ_01;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    logic [7:0] data_drive;
    logic data_enable;
    assign data = data_enable ? data_drive : 8'bz;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        begin
            // Check buffer empty flag
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: buffempty not high after reset", scenario);
            end
            
            // Check SPI control signals
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: ss not high after reset", scenario);
            end
            
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: senderr not low after reset", scenario);
            end
            
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: charreceived not low after reset", scenario);
            end
            
            // Check data bus is high impedance only when not driving it
            if (!data_enable && data !== 8'bz) begin
                $fatal(1, "FAIL: [REQ_01] %s: data bus not high impedance after reset", scenario);
            end
            
            // Check SPI clock is in idle state
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: sck not low after reset", scenario);
            end
            
            // Check MOSI is high (idle state)
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: mosi not high after reset", scenario);
            end
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active;
        begin
            // Apply reset
            rst = 1'b1;
            @(negedge clk);
            
            // Check all outputs after reset
            check_reset_state("reset_active");
            
            // Verify reset remains active with different input combinations
            data_enable = 1'b1;
            data_drive = 8'hA5;
            wr = 1'b1;
            rd = 1'b1;
            prescaller = 3'b101;
            lsbfirst = 1'b1;
            mode = 2'b11;
            res_senderr = 1'b1;
            miso = 1'b0;
            
            @(negedge clk);
            
            // Check outputs still in reset state (skip data bus check since we're driving it)
            check_reset_state("reset_active_with_inputs");
            
            // Cleanup
            data_enable = 1'b0;
            data_drive = 8'bz;
            wr = 1'b0;
            rd = 1'b0;
            res_senderr = 1'b0;
        end
    endtask
    
    // Test scenario: reset_released
    task test_reset_released;
        begin
            // Apply reset
            rst = 1'b1;
            @(negedge clk);
            
            // Release reset
            rst = 1'b0;
            @(negedge clk);
            
            // Check outputs remain in reset state after release
            check_reset_state("reset_released");
            
            // Verify no spurious activity after reset release
            @(negedge clk);
            check_reset_state("reset_released_settled");
            
            // Test that buffer remains empty and no transmission starts
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: ss went low without write operation");
            end
            
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: sck toggling without write operation");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst = 1'b0;
        data_enable = 1'b0;
        data_drive = 8'bz;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b1;
        
        // Wait for initial clock edges
        @(negedge clk);
        @(negedge clk);
        
        // Run test scenarios
        test_reset_active();
        test_reset_released();
        
        // Additional corner case: reset during operation
        begin
            // Start a write operation
            rst = 1'b0;
            @(negedge clk);
            data_enable = 1'b1;
            data_drive = 8'h55;
            wr = 1'b1;
            @(negedge clk);
            wr = 1'b0;
            data_enable = 1'b0;
            data_drive = 8'bz;
            
            // Wait for transmission to start
            repeat (4) @(negedge clk);
            
            // Apply reset during operation
            rst = 1'b1;
            @(negedge clk);
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            // Release reset
            rst = 1'b0;
            @(negedge clk);
            
            // Verify clean state after reset during operation
            check_reset_state("reset_during_operation_released");
            
            // Verify no transmission continues
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_during_operation: ss not high after reset release");
            end
        end
        
        // Test reset with different mode and prescaler values
        begin
            rst = 1'b1;
            @(negedge clk);
            
            // Set different configurations
            prescaller = 3'b111;
            lsbfirst = 1'b1;
            mode = 2'b10;
            
            @(negedge clk);
            check_reset_state("reset_different_config");
            
            rst = 1'b0;
            @(negedge clk);
            check_reset_state("reset_different_config_released");
        end
        
        // All tests passed
        $display("PASS: [REQ_01]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_01] Testbench timeout");
    end

endmodule
