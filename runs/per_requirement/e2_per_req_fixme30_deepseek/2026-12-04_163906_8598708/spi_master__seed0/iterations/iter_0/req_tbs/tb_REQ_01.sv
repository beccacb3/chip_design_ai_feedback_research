`timescale 1ns/1ps

module tb_REQ_01;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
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
    integer errors = 0;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        begin
            // Check buffer empty flag
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: buffempty not high after reset (got %b)", scenario, buffempty);
            end
            
            // Check SPI control signals
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: ss not high after reset (got %b)", scenario, ss);
            end
            
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: senderr not low after reset (got %b)", scenario, senderr);
            end
            
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: charreceived not low after reset (got %b)", scenario, charreceived);
            end
            
            // Check sck based on mode (default mode 0: CPOL=0, CPHA=0)
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: sck not low after reset (got %b)", scenario, sck);
            end
            
            // Check mosi (should be high when not transmitting)
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: mosi not high after reset (got %b)", scenario, mosi);
            end
            
            // Check data bus is high-impedance
            // Note: We can't directly check high-impedance, but we can check it's not driven
            // by attempting to drive it and seeing if it conflicts
            // For now, just verify the output signals
        end
    endtask
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1'b1;
            // Set all inputs to known values
            data = 8'h00;
            wr = 1'b0;
            rd = 1'b0;
            prescaller = 3'b000;
            miso = 1'b0;
            lsbfirst = 1'b0;
            mode = 2'b00;
            res_senderr = 1'b0;
            
            // Wait for reset to take effect
            @(posedge clk);
            #1;
            @(negedge clk);
            #1;
        end
    endtask
    
    // Task to release reset
    task release_reset();
        begin
            rst = 1'b0;
            @(posedge clk);
            #1;
            @(negedge clk);
            #1;
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active();
        begin
            $display("Testing reset_active scenario...");
            
            // Apply reset
            apply_reset();
            
            // Check all outputs during active reset
            check_reset_state("reset_active");
            
            // Also verify internal state via output behavior
            // Try to write data during reset - should not affect state
            wr = 1'b1;
            data = 8'hA5;
            @(posedge clk);
            #1;
            
            // Buffer should still be empty
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_active: buffempty changed during reset (got %b)", buffempty);
            end
            
            // ss should still be high
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_active: ss changed during reset (got %b)", ss);
            end
            
            // senderr should still be low
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_active: senderr changed during reset (got %b)", senderr);
            end
            
            // charreceived should still be low
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_active: charreceived changed during reset (got %b)", charreceived);
            end
            
            // Clear write
            wr = 1'b0;
            data = 8'h00;
        end
    endtask
    
    // Test scenario: reset_released
    task test_reset_released();
        begin
            $display("Testing reset_released scenario...");
            
            // Release reset
            release_reset();
            
            // Check outputs after reset release
            check_reset_state("reset_released");
            
            // Verify module is in idle state and ready for operation
            // Try a write operation - should succeed
            wr = 1'b1;
            data = 8'h55;
            @(posedge clk);
            #1;
            wr = 1'b0;
            
            // Buffer should not be empty after write
            if (buffempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: buffempty not low after write (got %b)", buffempty);
            end
            
            // ss should go low to start transmission
            if (ss !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: ss not low after write (got %b)", ss);
            end
            
            // Wait for transmission to complete
            // This depends on prescaler and word length
            // For prescaller=0, each bit takes 2 clock cycles
            // Total: 8 bits * 2 = 16 clock cycles
            repeat (20) @(posedge clk);
            #1;
            
            // Check that charreceived is set
            if (charreceived !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: charreceived not set after transmission (got %b)", charreceived);
            end
            
            // Check that ss returns high
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: ss not high after transmission (got %b)", ss);
            end
            
            // Check that buffempty is high again
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: buffempty not high after transmission (got %b)", buffempty);
            end
            
            // Read the received data
            rd = 1'b1;
            @(posedge clk);
            #1;
            rd = 1'b0;
            
            // Check charreceived is cleared after read
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: charreceived not cleared after read (got %b)", charreceived);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1'b0;
        data = 8'h00;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        miso = 1'b0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        
        // Wait for initial clock
        @(posedge clk);
        #1;
        
        // Run test scenarios
        test_reset_active();
        test_reset_released();
        
        // All tests passed
        $display("PASS: [REQ_01]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_01] Test timeout");
    end
    
endmodule
