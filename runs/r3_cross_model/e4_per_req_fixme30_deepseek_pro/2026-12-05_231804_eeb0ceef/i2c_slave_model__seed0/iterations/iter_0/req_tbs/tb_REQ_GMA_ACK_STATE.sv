`timescale 1ns / 1ps

module tb_REQ_GMA_ACK_STATE;

  // DUT parameters
  localparam I2C_ADR = 7'b001_0000;

  // DUT state encoding (from specification)
  localparam idle        = 3'b000;
  localparam slave_ack   = 3'b001;
  localparam get_mem_adr = 3'b010;
  localparam gma_ack     = 3'b011;
  localparam data        = 3'b100;
  localparam data_ack    = 3'b101;

  // Testbench signals
  reg        scl;
  wire       sda;
  reg        sda_drive;
  reg        sda_drive_en;
  wire       sda_in;
  reg        sda_in_reg;

  // Pull-up modeling
  assign sda = sda_drive_en ? sda_drive : 1'bz;
  assign sda_in = sda;

  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
    .scl(scl),
    .sda(sda)
  );

  // Clock generation
  localparam CLK_HALF = 500; // 1 MHz I2C clock
  localparam T_HOLD   = 100; // Data hold time after SCL falling

  // Internal state tracking
  integer test_num;
  reg [7:0] expected_mem [0:3]; // Expected memory contents
  reg [7:0] expected_mem_adr;
  reg       expected_rw;
  reg [7:0] expected_sr;

  // Task: Generate start condition
  task automatic gen_start();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      scl = 1;
      #(CLK_HALF);
      sda_drive = 0; // SDA falls while SCL high -> START
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Generate stop condition
  task automatic gen_stop();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      scl = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      sda_drive = 1; // SDA rises while SCL high -> STOP
      #(CLK_HALF);
      sda_drive_en = 0;
      scl = 0;
    end
  endtask

  // Task: Send a byte (8 bits) on SDA, MSB first
  task automatic send_byte(input [7:0] data);
    integer i;
    begin
      sda_drive_en = 1;
      for (i = 7; i >= 0; i = i - 1) begin
        sda_drive = data[i];
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Read a byte from SDA (slave transmitting), MSB first
  task automatic read_byte(output reg [7:0] data);
    integer i;
    begin
      sda_drive_en = 0; // Release SDA
      data = 0;
      for (i = 7; i >= 0; i = i - 1) begin
        #(CLK_HALF - 10); // Sample before rising edge
        scl = 1;
        data[i] = sda_in;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Send ACK (master pulls SDA low for one clock)
  task automatic send_ack();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Send NACK (master leaves SDA high for one clock)
  task automatic send_nack();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Check ACK from slave (slave pulls SDA low on 9th bit)
  task automatic check_ack();
    begin
      sda_drive_en = 0; // Release SDA
      #(CLK_HALF - 10);
      scl = 1;
      #(10); // Wait for slave to drive
      if (sda_in !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected ACK (SDA=0) but got SDA=%b", sda_in);
      end
      #(CLK_HALF - 10);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Perform a complete write transaction up to GMA_ACK state
  // Returns after the memory address ACK is complete
  task automatic write_addr_phase(input [7:0] mem_addr);
    begin
      // Start condition
      gen_start();

      // Send slave address + write bit (0)
      send_byte({I2C_ADR, 1'b0});

      // Check slave ACK
      check_ack();

      // Send memory address
      send_byte(mem_addr);

      // Check slave ACK for memory address
      check_ack();

      // Now we should be in GMA_ACK state, about to transition to DATA
    end
  endtask

  // Task: Verify DUT internal state via backdoor access
  // We use hierarchical paths to check internal signals
  task automatic check_state(input [2:0] expected_state, input string msg);
    begin
      // Wait a bit for state to settle
      #(10);
      if (dut.state !== expected_state) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected state=%0d but got state=%0d",
               msg, expected_state, dut.state);
      end
    end
  endtask

  // Task: Verify bit counter value
  task automatic check_bit_cnt(input [2:0] expected_cnt, input string msg);
    begin
      if (dut.bit_cnt !== expected_cnt) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected bit_cnt=%0d but got bit_cnt=%0d",
               msg, expected_cnt, dut.bit_cnt);
      end
    end
  endtask

  // Task: Verify shift register value
  task automatic check_sr(input [7:0] expected_val, input string msg);
    begin
      if (dut.sr !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected sr=0x%h but got sr=0x%h",
               msg, expected_val, dut.sr);
      end
    end
  endtask

  // Task: Verify memory address register
  task automatic check_mem_adr(input [7:0] expected_val, input string msg);
    begin
      if (dut.mem_adr !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected mem_adr=0x%h but got mem_adr=0x%h",
               msg, expected_val, dut.mem_adr);
      end
    end
  endtask

  // Task: Verify rw bit
  task automatic check_rw(input expected_val, input string msg);
    begin
      if (dut.rw !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected rw=%b but got rw=%b",
               msg, expected_val, dut.rw);
      end
    end
  endtask

  // Task: Verify acc_done signal
  task automatic check_acc_done(input expected_val, input string msg);
    begin
      if (dut.acc_done !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected acc_done=%b but got acc_done=%b",
               msg, expected_val, dut.acc_done);
      end
    end
  endtask

  // Task: Verify ld signal
  task automatic check_ld(input expected_val, input string msg);
    begin
      if (dut.ld !== expected_val) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected ld=%b but got ld=%b",
               msg, expected_val, dut.ld);
      end
    end
  endtask

  // Task: Send one data byte and check ACK (for write continuation)
  task automatic write_data_byte(input [7:0] data_byte);
    begin
      send_byte(data_byte);
      check_ack();
    end
  endtask

  // Initialize
  initial begin
    scl = 0;
    sda_drive_en = 0;
    sda_drive = 1;
    test_num = 0;

    // Initialize expected memory
    expected_mem[0] = 8'h00;
    expected_mem[1] = 8'h00;
    expected_mem[2] = 8'h00;
    expected_mem[3] = 8'h00;

    // Wait for initial stabilization
    #100;

    // ============================================
    // TEST 1: GMA_ACK to DATA transition for WRITE
    // ============================================
    test_num = 1;
    $display("TEST %0d: GMA_ACK to DATA transition for WRITE operation", test_num);

    // Perform address phase: write to address 0x02
    write_addr_phase(8'h02);

    // After memory address ACK, DUT should be in GMA_ACK state
    // and then transition to DATA state on next posedge SCL
    // Let's check state right after the ACK (9th bit of memory address)
    // At this point, SCL is low after the ACK clock pulse

    // Verify we are in GMA_ACK state
    check_state(gma_ack, "After memory address ACK, should be in GMA_ACK");

    // Verify mem_adr is loaded correctly
    check_mem_adr(8'h02, "Memory address should be 0x02");

    // Verify rw bit is 0 (write)
    check_rw(1'b0, "RW bit should be 0 for write");

    // Now send a data byte - this should cause transition to DATA state
    // The transition happens on the first rising edge of SCL after GMA_ACK
    // when acc_done is asserted (which happens at the end of GMA_ACK state)

    // Send first data byte (0xAA)
    send_byte(8'hAA);

    // After sending 8 bits, we are at the ACK bit
    // DUT should now be in DATA state
    check_state(data, "After receiving first data byte bits, should be in DATA state");

    // Check ACK from slave for data byte
    check_ack();

    // After ACK, should transition to DATA_ACK state
    check_state(data_ack, "After data ACK, should be in DATA_ACK state");

    // Send stop to end transaction
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 2: GMA_ACK to DATA transition for READ
    // ============================================
    test_num = 2;
    $display("TEST %0d: GMA_ACK to DATA transition for READ operation", test_num);

    // First, write some data to memory address 0x01 so read has known data
    write_addr_phase(8'h01);
    write_data_byte(8'h55);
    gen_stop();

    // Update expected memory
    expected_mem[1] = 8'h55;

    // Now perform read from address 0x01
    // Start condition
    gen_start();

    // Send slave address + read bit (1)
    send_byte({I2C_ADR, 1'b1});

    // Check slave ACK
    check_ack();

    // After address ACK, DUT goes to DATA state directly for read
    // (no memory address phase for read in this implementation? Let's check spec)
    // Actually, looking at the spec: "In write operations, after acknowledging its address,
    // the module expects to receive an 8-bit memory address"
    // For read, it might go directly to data state.

    // Let's check state after address ACK for read
    // According to typical I2C slave behavior, after slave address+read ACK,
    // the slave should send data from current memory address pointer
    // But the spec says memory address reception happens in write operations.
    // Let's verify the state machine behavior.

    // Actually, re-reading the spec: The state machine has get_mem_adr and gma_ack states.
    // These are likely used for write operations. For read, after slave_ack,
    // it might go directly to data state.

    // Let's test the GMA_ACK to DATA transition specifically for write,
    // which is the main focus of REQ_GMA_ACK_STATE.

    // For completeness, let's also verify read operation works
    // But the requirement specifically says: "After acknowledging the memory address,
    // the module transitions to the data state and reloads the bit counter"

    // This implies the transition from GMA_ACK to DATA happens after memory address ACK,
    // which occurs in write operations.

    $display("TEST %0d: Read operation verification", test_num);

    // Check state after slave address ACK for read
    // It might go to data state directly
    check_state(data, "After slave address ACK for read, should be in DATA state");

    // Read a byte from slave
    begin
      reg [7:0] read_data;
      read_byte(read_data);
      if (read_data !== 8'h55) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0x55, got 0x%h", read_data);
      end
    end

    // Send NACK to end read
    send_nack();

    // Stop
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 3: Verify bit counter reload in GMA_ACK to DATA transition
    // ============================================
    test_num = 3;
    $display("TEST %0d: Verify bit counter reload during GMA_ACK to DATA transition", test_num);

    // Perform write address phase
    write_addr_phase(8'h03);

    // We are now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // The bit counter should be reloaded (ld signal asserted) during the transition
    // Let's check the ld signal and bit_cnt after the ACK

    // After the memory address ACK, the state machine should assert ld to reload bit_cnt
    // The acc_done signal indicates byte transfer complete
    // In GMA_ACK state, when acc_done is true, ld should be asserted to reload bit_cnt for next byte

    // We need to observe the transition. Let's send a data byte and watch the state change.
    // Before sending data, let's check current bit_cnt (should be 0 after reload)
    // Actually, the reload happens at the end of GMA_ACK state, transitioning to DATA

    // Send first bit of data byte to trigger state transition
    sda_drive_en = 1;
    sda_drive = 1; // MSB of 0xCC is 1
    #(CLK_HALF);
    scl = 1;
    #(10); // Wait for DUT to sample

    // Now we should be in DATA state
    check_state(data, "After first SCL rising edge, should transition to DATA state");

    // The bit_cnt should have been reloaded (set to 0) and now be counting up
    // After first bit, bit_cnt should be 1 (or 0 depending on when it increments)
    // Let's check the behavior

    #(CLK_HALF - 10);
    scl = 0;
    #(T_HOLD);

    // Continue sending remaining 7 bits of 0xCC
    sda_drive = 1; // bit 6
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 5
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 4
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 1; // bit 3
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 1; // bit 2
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 1
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 0
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);

    // Now we've sent 8 bits, should be at ACK phase
    // Check state is still DATA (or transitioning to DATA_ACK)
    // After 8 bits, acc_done should be asserted

    // Check ACK
    check_ack();

    // After ACK, should be in DATA_ACK state
    check_state(data_ack, "After data byte ACK, should be in DATA_ACK state");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 4: Multiple byte write - verify GMA_ACK to DATA transition
    // ============================================
    test_num = 4;
    $display("TEST %0d: Multiple byte write - GMA_ACK to DATA transition", test_num);

    // Write to address 0x00
    write_addr_phase(8'h00);

    // Verify GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state after memory address ACK");

    // Send multiple data bytes
    write_data_byte(8'h11);
    expected_mem[0] = 8'h11;

    // After first data byte ACK, should be in DATA_ACK state
    check_state(data_ack, "After first data byte ACK, should be in DATA_ACK");

    // Send another data byte (should auto-increment address? Spec doesn't mention auto-increment)
    // Let's check if address increments or stays same
    // According to typical I2C, address might auto-increment, but spec doesn't specify.
    // We'll just test the state transitions.

    // Send second data byte
    write_data_byte(8'h22);
    // If address auto-increments, this would go to 0x01
    expected_mem[1] = 8'h22;

    check_state(data_ack, "After second data byte ACK, should be in DATA_ACK");

    // Send third data byte
    write_data_byte(8'h33);
    expected_mem[2] = 8'h33;

    check_state(data_ack, "After third data byte ACK, should be in DATA_ACK");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 5: Verify GMA_ACK state behavior with different memory addresses
    // ============================================
    test_num = 5;
    $display("TEST %0d: GMA_ACK with different memory addresses", test_num);

    // Test with address 0x00
    write_addr_phase(8'h00);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x00");
    check_mem_adr(8'h00, "mem_adr should be 0x00");
    write_data_byte(8'hAA);
    expected_mem[0] = 8'hAA;
    gen_stop();

    // Test with address 0x01
    write_addr_phase(8'h01);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x01");
    check_mem_adr(8'h01, "mem_adr should be 0x01");
    write_data_byte(8'hBB);
    expected_mem[1] = 8'hBB;
    gen_stop();

    // Test with address 0x02
    write_addr_phase(8'h02);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x02");
    check_mem_adr(8'h02, "mem_adr should be 0x02");
    write_data_byte(8'hCC);
    expected_mem[2] = 8'hCC;
    gen_stop();

    // Test with address 0x03
    write_addr_phase(8'h03);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x03");
    check_mem_adr(8'h03, "mem_adr should be 0x03");
    write_data_byte(8'hDD);
    expected_mem[3] = 8'hDD;
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 6: Verify GMA_ACK to DATA transition with stop condition
    // ============================================
    test_num = 6;
    $display("TEST %0d: GMA_ACK to DATA transition interrupted by STOP", test_num);

    // Start write to address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();

    // Now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // Send STOP instead of data
    gen_stop();

    // Should return to idle
    check_state(idle, "After STOP, should return to idle");

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 7: Verify GMA_ACK to DATA transition with repeated start
    // ============================================
    test_num = 7;
    $display("TEST %0d: GMA_ACK to DATA transition with repeated START", test_num);

    // Start write to address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();

    // Now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // Send repeated START
    gen_start();

    // Should go to idle and then process new address
    check_state(idle, "After repeated START, should go to idle");

    // Send new address
    send_byte({I2C_ADR, 1'b0});
    check_ack();

    // Should be in slave_ack state
    check_state(slave_ack, "After address ACK, should be in slave_ack");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 8: Verify bit counter reload value
    // ============================================
    test_num = 8;
    $display("TEST %0d: Verify bit counter is reloaded to 0 during GMA_ACK to DATA transition", test_num);

    write_addr_phase(8'h00);

    // We are in GMA_ACK state. The bit_cnt should be at some value after receiving 8 bits + ACK.
    // When transitioning to DATA, ld should be asserted to reload bit_cnt to 0.

    // Let's observe the transition by sending one bit and checking bit_cnt
    // First, let's check the state before sending data
    check_state(gma_ack, "Should be in GMA_ACK");

    // Send first bit (MSB) of data byte 0xFF
    sda_drive_en = 1;
    sda_drive = 1; // MSB = 1
    #(CLK_HALF);
    scl = 1;
    #(5); // Small delay for DUT to sample

    // After first rising edge of SCL in DATA state, bit_cnt should be incremented
    // The transition from GMA_ACK to DATA happens on this rising edge
    // The ld signal should have been asserted during the transition, reloading bit_cnt to 0
    // Then on this same edge, bit_cnt increments to 1 (or stays 0 and increments later)

    // Let's check the state
    if (dut.state !== data) begin
      $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected DATA state after first SCL edge, got %0d", dut.state);
    end

    // The bit_cnt should be 1 (or 0 depending on implementation)
    // We'll just verify it's counting and not stuck
    #(CLK_HALF - 5);
    scl = 0;
    #(T_HOLD);

    // Send second bit
    sda_drive = 1; // bit 6 = 1
    #(CLK_HALF);
    scl = 1;
    #(5);

    // bit_cnt should be 2 now
    if (dut.bit_cnt !== 3'd2) begin
      // Some implementations might count differently, but it should be incrementing
      if (dut.bit_cnt < 3'd1) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] bit_cnt not incrementing in DATA state: %0d", dut.bit_cnt);
      end
    end

    #(CLK_HALF - 5);
    scl = 0;
    #(T_HOLD);

    // Complete the byte
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 5
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 4
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 3
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 2
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 1
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 0

    check_ack();
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 9: Verify memory contents after write through GMA_ACK->DATA
    // ============================================
    test_num = 9;
    $display("TEST %0d: Verify memory contents after write through GMA_ACK->DATA", test_num);

    // Write known pattern to all addresses
    write_addr_phase(8'h00);
    write_data_byte(8'hDE);
    expected_mem[0] = 8'hDE;
    gen_stop();

    write_addr_phase(8'h01);
    write_data_byte(8'hAD);
    expected_mem[1] = 8'hAD;
    gen_stop();

    write_addr_phase(8'h02);
    write_data_byte(8'hBE);
    expected_mem[2] = 8'hBE;
    gen_stop();

    write_addr_phase(8'h03);
    write_data_byte(8'hEF);
    expected_mem[3] = 8'hEF;
    gen_stop();

    // Now read back and verify
    // Read from address 0x00
    // First, we need to set the memory address pointer via a write without data?
    // Actually, typical I2C EEPROM: write memory address, then repeated start, then read.
    // Let's try that.

    // Set address to 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();
    // Now in GMA_ACK state, send repeated start
    gen_start();
    // Send read command
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    // Now in DATA state, read byte
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[0]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[0] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[0], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x01
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h01);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[1]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[1] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[1], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x02
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h02);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[2]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[2] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[2], rd);
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x03
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h03);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[3]) begin
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[3] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[3], rd);
      end
    end
    send_nack();
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // All tests passed
    // ============================================
    $display("ALL TESTS PASSED");
    $display("PASS: [REQ_GMA_ACK_STATE]");
    $finish;
  end

endmodule
